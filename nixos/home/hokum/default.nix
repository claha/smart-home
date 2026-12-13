{
  hokumPackage,
  lib,
  pkgs,
  ...
}:

{
  home.packages = [ hokumPackage ];

  home.file.".config/hokum/config.kdl".source = ./config.kdl;

  systemd.user.services.poweralertd = {
    Unit = {
      Description = "Battery level warnings, shown through Hokum";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${lib.getExe pkgs.poweralertd}";
      Restart = "on-failure";
      RestartSec = 10;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
