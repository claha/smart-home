{
  config,
  pkgs,
  lib,
  hostname,
  hostConfig,
  ...
}:

let
  smartdNotify = pkgs.writeShellScript "smartd-ntfy-notify" ''
        set -u
        ${pkgs.coreutils}/bin/cat >/dev/null

        subject="''${SMARTD_SUBJECT:-SMART warning}"
        device="''${SMARTD_DEVICESTRING:-unknown device}"
        message="''${SMARTD_MESSAGE:-no details}"

        body="**''${subject}** on ${hostname}

    - Device: ''${device}
    - Message: ''${message}"
        title="SMART alert: ${hostname}"

        send() {
          ${pkgs.curl}/bin/curl -fsS -m 10 -o /dev/null \
            -H "Title: ''${title}" \
            -H "Priority: high" \
            -H "Tags: warning,floppy_disk" \
            -H "Markdown: yes" \
            --data-binary "''${body}" "$1"
        }

        send "https://ntfy.${config.homelab.domain}/agent" \
          || send "http://${hostConfig.hosts.naruto.ip.lan}:2586/agent" \
          || true
  '';
in
{
  options.homelab.domain = lib.mkOption {
    type = lib.types.str;
    default = "hallstrom.duckdns.org";
    description = "The domain name for the homelab";
  };

  config = {
    home-manager.extraSpecialArgs = {
      domain = config.homelab.domain;
    };

    nix = {
      settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        warn-dirty = false;
        download-buffer-size = "32M";
        extra-substituters = [ "https://cache.numtide.com" ];
        extra-trusted-public-keys = [ "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=" ];
        trusted-users = [ "@wheel" ];
      };
      gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 7d";
      };
    };

    nixpkgs.config = {
      allowUnfree = true;
      permittedInsecurePackages = [
        "immich-2.7.5"
      ];
    };

    networking.hostName = hostname;
    services.resolved.settings.Resolve.ResolveUnicastSingleLabel = true;

    time.timeZone = "Europe/Stockholm";
    i18n.defaultLocale = "en_US.UTF-8";
    i18n.extraLocaleSettings = {
      LC_ADDRESS = "sv_SE.UTF-8";
      LC_IDENTIFICATION = "sv_SE.UTF-8";
      LC_MEASUREMENT = "sv_SE.UTF-8";
      LC_MONETARY = "sv_SE.UTF-8";
      LC_NAME = "sv_SE.UTF-8";
      LC_NUMERIC = "sv_SE.UTF-8";
      LC_PAPER = "sv_SE.UTF-8";
      LC_TELEPHONE = "sv_SE.UTF-8";
      LC_TIME = "sv_SE.UTF-8";
    };
    console = {
      font = "Lat2-Terminus16";
      keyMap = "sv-latin1";
    };

    fonts.packages = with pkgs; [
      nerd-fonts.jetbrains-mono
    ];

    environment.systemPackages = with pkgs; [
      wget
      unzip
      zip
      jq
      tree
      ripgrep
      screen
      gnupg
      pinentry-curses
      iputils
      bind
      traceroute
      nmap
      inetutils
      tcpdump
      just
      gh
      forgejo-cli
    ];

    programs.gnupg.agent = {
      enable = true;
      enableSSHSupport = true;
      pinentryPackage = pkgs.pinentry-curses;
      settings = {
        default-cache-ttl = 28800;
        max-cache-ttl = 259200;
      };
    };

    networking.firewall = {
      enable = true;
    };

    users.users.root = {
      hashedPassword = "$y$j9T$34LfiN5xR4g6xgi1ISI.Z.$bgkESj4NELMNycLWNDykVm.XkxHbNaOMxET4/pJtZOD";
    };

    services.fstrim = {
      enable = true;
      interval = "weekly";
    };

    services.btrfs.autoScrub = lib.mkIf (config.fileSystems."/".fsType == "btrfs") {
      enable = true;
      interval = "weekly";
    };

    services.smartd = {
      enable = true;
      autodetect = true;
      notifications.wall.enable = false;
      notifications.mail = {
        enable = true;
        sender = "smartd@${hostname}";
        recipient = "root";
        mailer = smartdNotify;
      };
    };
  };
}
