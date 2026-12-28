{
  config,
  lib,
  ...
}:

let
  cfg = config.homelab.pi-roam;
in
{
  options.homelab.pi-roam = {
    enable = lib.mkEnableOption "Pi Roam (user service via home-manager)";

    port = lib.mkOption {
      type = lib.types.port;
      default = 8799;
      description = "Port Pi Roam listens on.";
    };
  };

  config = lib.mkIf cfg.enable {
    networking.firewall.allowedTCPPorts = [ cfg.port ];
  };
}
