{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
    ./../../services
  ];

  # Bootloader
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Networking
  systemd.services.NetworkManager-wait-online.enable = lib.mkForce false;
  networking = {
    networkmanager.enable = true;
    interfaces = {
      enp1s0 = {
        wakeOnLan.enable = true;
      };
    };
  };

  homelab = {
    audiobookshelf.enable = true;
    blocky.enable = true;
    homepage.enable = true;
    music-assistant.enable = true;
    jellyfin = {
      enable = true;
      hardwareAcceleration = true;
    };
    pinchflat.enable = true;
    transmission.enable = true;
    traefik.enable = true;
    opencode.enable = true;
    t3code.enable = true;
  };

  services.beszel.agent.environment.EXTRA_FILESYSTEMS = "/media";

  # Did you read the comment?
  system.stateVersion = "24.05";
}
