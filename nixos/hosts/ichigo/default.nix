{
  config,
  pkgs,
  homeUser,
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
  boot.kernelPackages = pkgs.linuxPackages_latest;

  networking = {
    useNetworkd = true;
    wireless.iwd = {
      enable = true;
    };
  };

  # Enable bluetooth
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  services.upower = {
    enable = true;
    percentageLow = 25;
    percentageCritical = 10;
  };

  # Keep running with the lid closed when an external display is connected.
  # The Hyprland lid watcher turns the internal panel off in that case.
  services.logind.settings.Login = {
    HandleLidSwitch = "suspend";
    HandleLidSwitchDocked = "ignore";
  };

  services.gnome.gnome-keyring.enable = true;

  # Enable autlogin and hyprland
  services.greetd = {
    enable = true;
    settings = {
      default_session = {
        command = "start-hyprland";
        user = homeUser;
      };
    };
  };
  programs.hyprland = {
    enable = true;
    package = pkgs.unstable.hyprland;
  };

  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config = {
      common.default = [
        "hyprland"
        "gtk"
      ];
      hyprland.default = [
        "hyprland"
        "gtk"
      ];
    };
  };

  # Sound
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  homelab = {
    docker.enable = true;
    ollama.enable = true;
    opencode.enable = true;
  };

  users.users.${homeUser}.linger = true;

  myServices.udev = {
    enable = true;
    devices = [
      {
        serial = "E0C9125B0D9B";
        mountPoint = "/mnt/rp2040";
        user = homeUser;
      }
    ];
  };

  # Packages
  environment.systemPackages = with pkgs; [
    firefox
    google-chrome
    bitwarden-desktop
    pkgs.unstable.orca-slicer
  ];

  # Did you read the comment?
  system.stateVersion = "25.05";
}
