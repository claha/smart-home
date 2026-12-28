{
  config,
  lib,
  pkgs,
  osConfig,
  domain,
  ...
}:

let
  cfg = osConfig.homelab.pi-roam;

  pi-roam = pkgs.callPackage ../../pkgs/pi-roam/package.nix { };
in
{
  config = lib.mkIf cfg.enable {
    home.packages = [ pi-roam ];

    # "$NAME" would be read from the login shell, not from the service.
    # "!command" runs with the service's environment instead.
    xdg.configFile."pi/server/default/models.json".text = builtins.toJSON {
      providers.opencode-go.apiKey = "!printenv OPENCODE_API_KEY";
    };

    systemd.user.services.pi-roam = {
      Unit = {
        Description = "Pi Roam server";
        After = [
          "network.target"
          "agenix.service"
        ];
      };
      Service = {
        Type = "forking";
        ExecStart = "${lib.getExe pi-roam} --host 0.0.0.0 --port ${toString cfg.port} --public-host pi-roam.${domain}";
        WorkingDirectory = config.home.homeDirectory;
        EnvironmentFile = "%t/agenix/opencode-api-key";
        Restart = "on-failure";
        RestartSec = 5;
      };
      Install.WantedBy = [ "default.target" ];
    };
  };
}
