{
  config,
  lib,
  ...
}:

let
  cfg = config.homelab.logging;
in
{
  options.homelab.logging = {
    enable = lib.mkEnableOption "remote syslog collection";

    retentionDays = lib.mkOption {
      type = lib.types.ints.positive;
      default = 30;
      description = "How many days of remote syslog files to keep.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.rsyslogd = {
      enable = true;
      extraConfig = ''
        # Receive syslog from network devices (Ruckus APs, switches, etc.).
        $ModLoad imudp
        $UDPServerRun 514
        $ModLoad imtcp
        $InputTCPServerRun 514

        # One file per host and program:
        #   /var/log/remote/<hostname>/<program>.log
        $template RemoteLogs,"/var/log/remote/%HOSTNAME%/%PROGRAMNAME%.log"
        $FileCreateMode 0644
        $DirCreateMode 0755

        *.* ?RemoteLogs
        & stop
      '';
    };

    systemd.tmpfiles.rules = [
      "d /var/log/remote 0755 root root -"
    ];

    services.logrotate.settings.remoteSyslog = {
      files = [ "/var/log/remote/*/*.log" ];
      frequency = "daily";
      rotate = cfg.retentionDays;
      compress = true;
      copytruncate = true;
      missingok = true;
      notifempty = true;
    };

    # The APs and switch are on the normal LAN, not Tailscale.
    networking.firewall.interfaces.eno1 = {
      allowedUDPPorts = [ 514 ];
      allowedTCPPorts = [ 514 ];
    };
  };
}
