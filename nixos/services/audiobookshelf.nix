{
  config,
  lib,
  pkgs,
  hostConfig,
  ...
}:

let
  cfg = config.homelab.audiobookshelf;
  naruto = hostConfig.hosts.naruto.ip.lan;
  # nixpkgs sets WorkingDirectory to /var/lib/<dataDir>; Audiobookshelf
  # keeps its own nightly backups in <workingDir>/metadata/backups.
  backupsDir = "/var/lib/${config.services.audiobookshelf.dataDir}/metadata/backups";

  gatusNotify = pkgs.writeShellScript "restic-audiobookshelf-gatus-notify" ''
    set -u
    if [ -r ${config.age.secrets.gatus-push-token.path} ]; then
      set -a
      . ${config.age.secrets.gatus-push-token.path}
      set +a
    fi
    if [ -z "''${GATUS_PUSH_TOKEN:-}" ]; then
      exit 0
    fi

    result="''${SERVICE_RESULT:-unknown}"
    if [ "$result" = "success" ]; then
      success=true
      error=""
    else
      success=false
      error="restic backup failed: ''${result}"
      if [ -n "''${EXIT_STATUS:-}" ]; then
        error="''${error} (exit ''${EXIT_STATUS})"
      fi
    fi

    ${pkgs.curl}/bin/curl -fsS -m 10 -o /dev/null \
      --request POST --get \
      --header "Authorization: Bearer ''${GATUS_PUSH_TOKEN}" \
      --data-urlencode "success=''${success}" \
      --data-urlencode "error=''${error}" \
      "http://${naruto}:8080/api/v1/endpoints/Backup_Audiobookshelf/external" \
      || true
  '';
in
{
  options.homelab.audiobookshelf = {
    enable = lib.mkEnableOption "Audiobookshelf";
  };

  config = lib.mkIf cfg.enable {
    services.audiobookshelf = {
      enable = true;
      package = pkgs.unstable.audiobookshelf;
      host = "0.0.0.0";
      port = 13378;
      openFirewall = true;
    };

    services.restic.backups.audiobookshelf = {
      initialize = true;
      paths = [ backupsDir ];
      repository = "s3:https://rustfs.hallstrom.duckdns.org/backups/audiobookshelf";
      environmentFile = config.age.secrets.restic-s3.path;
      passwordFile = config.age.secrets.restic-password.path;
      timerConfig = {
        OnCalendar = "03:00";
        Persistent = true;
        RandomizedDelaySec = "10m";
      };
      pruneOpts = [
        "--keep-daily 7"
        "--keep-weekly 4"
        "--keep-monthly 6"
      ];
    };

    systemd.services."restic-backups-audiobookshelf".serviceConfig.ExecStopPost = lib.mkAfter [
      gatusNotify
    ];
  };
}
