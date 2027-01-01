{
  config,
  lib,
  pkgs,
  hostConfig,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
    ./disko-config.nix
    ./../../services
  ];

  # Bootloader
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Silence mdadm warning: mdmon needs MAILADDR or PROGRAM set
  boot.swraid.mdadmConf = ''
    MAILADDR root
  '';

  # Networking
  networking = {
    useNetworkd = true;
    interfaces = {
      eno1 = {
        wakeOnLan.enable = true;
      };
      ens2 = {
        wakeOnLan.enable = true;
        ipv4.addresses = [
          {
            address = hostConfig.hosts.eren.ip.direct;
            prefixLength = 30;
          }
        ];
      };
    };
  };
  systemd.network.networks."40-ens2".linkConfig.RequiredForOnline = "no";

  services.snapper = {
    cleanupInterval = "1d";
    persistentTimer = false;
    snapshotInterval = "*:0/15";
    snapshotRootOnBoot = false;
    filters = null;
    configs = {
      home = {
        SUBVOLUME = "/home";
        FSTYPE = "btrfs";
        ALLOW_USERS = [ ];
        ALLOW_GROUPS = [ ];
        TIMELINE_CREATE = true;
        TIMELINE_CLEANUP = true;
        TIMELINE_LIMIT_HOURLY = 10;
        TIMELINE_LIMIT_DAILY = 7;
        TIMELINE_LIMIT_WEEKLY = 4;
        TIMELINE_LIMIT_MONTHLY = 12;
        TIMELINE_LIMIT_QUARTERLY = 0;
        TIMELINE_LIMIT_YEARLY = 0;
      };
    };
  };

  homelab = {
    logging.enable = true;
    memos.enable = true;
    ollama.enable = true;
    open-webui.enable = false;
    wyoming.enable = true;
    immich.enable = true;
    minetest-server.enable = true;
    rustfs.enable = true;
    forgejo.enable = true;
    hermes-vm.enable = true;
    opencode.enable = true;
    t3code.enable = true;
    pi-roam.enable = true;
    bambuddy.enable = true;
  };

  services.beszel.agent.environment.EXTRA_FILESYSTEMS = "/data,/storage";

  # Did you read the comment?
  system.stateVersion = "25.05";
}
