{ config, pkgs, ... }:

{
  imports = [
    ./agents
    ./bash
    ./development
    ./git
    ./opencode
    ./pi-roam
    ./t3code
  ];

  home.username = "manager";
  home.homeDirectory = "/home/manager";
  home.stateVersion = "26.05";

  home.packages = with pkgs; [
    emacs-nox
    mcp-nixos
  ];
}
