{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.homelab.t3code;
  port = 3773;
in
{
  options.homelab.t3code = {
    enable = lib.mkEnableOption "T3 Code Web Interface (user service via home-manager)";
  };

  config = lib.mkIf cfg.enable {
    networking.firewall.allowedTCPPorts = [ port ];
  };
}
