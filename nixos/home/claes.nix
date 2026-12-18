{
  config,
  lib,
  pkgs,
  llmAgents,
  ...
}:

{
  imports = [
    ./agents
    ./bash
    ./development
    ./emacs
    ./git
    ./hyprland
    ./hex
    ./hokum
    ./neovim
    ./opencode
    ./wezterm
    ./web-apps
  ];

  home.username = "claes";
  home.homeDirectory = "/home/claes";
  home.stateVersion = "26.05";
  home.packages = [
    pkgs.mcp-nixos
    (llmAgents.t3code-desktop.override {
      t3code = llmAgents.t3code.override { providerPackages = [ ]; };
    })
  ];
}
