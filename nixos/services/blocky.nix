{
  config,
  lib,
  pkgs,
  hostConfig,
  ...
}:

let
  cfg = config.homelab.blocky;
  domain = config.homelab.domain;
  host = hostConfig.hosts.${config.networking.hostName};
  luffy = hostConfig.hosts.luffy;
  eren = hostConfig.hosts.eren;
in
{
  options.homelab.blocky = {
    enable = lib.mkEnableOption "Blocky DNS proxy and ad-blocker";
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ pkgs.blocky ];
    services.blocky = {
      enable = true;
      package = pkgs.unstable.blocky;
      # enableConfigCheck = true;
      settings = {
        ports = {
          # Don't bind loopback: systemd-resolved owns 127.0.0.53/54:53.
          # freeBind covers the interfaces coming up after blocky starts.
          dns = [
            "${host.ip.lan}:53"
            "${host.ip.tailscale}:53"
          ];
          freeBind = true;
          http = 4000;
        };

        upstreams = {
          groups = {
            default = [
              "https://1.1.1.1/dns-query"
              "https://1.0.0.1/dns-query"
            ];
          };
        };

        bootstrapDns = [
          "tcp+udp:1.1.1.1"
          "tcp+udp:1.0.0.1"
        ];

        customDNS = {
          mapping = {
            "${domain}" = "${luffy.ip.lan},${luffy.ip.tailscale}";
            # Forgejo's SSH server lives on eren; more specific entries win in
            # blocky, so this name bypasses the catch-all above.
            "git.${domain}" = "${eren.ip.lan},${eren.ip.tailscale}";
          };
        };

        caching = {
          minTime = "5m";
          maxTime = "1h";
          prefetching = true;
          cacheTimeNegative = "30m";
        };

        blocking = {
          denylists = {
            ads = [
              "https://cdn.jsdelivr.net/gh/hagezi/dns-blocklists@latest/wildcard/pro.txt"
            ];
            malware = [
              "https://cdn.jsdelivr.net/gh/hagezi/dns-blocklists@latest/wildcard/tif.txt"
            ];
          };
          clientGroupsBlock = {
            default = [
              "ads"
              "malware"
            ];
          };
          blockType = "zeroIP";
          loading = {
            strategy = "blocking";
            downloads.cachePath = "/var/cache/blocky/lists";
          };
        };

        statistics = {
          enable = true;
        };
      };
    };

    systemd.services.blocky = {
      after = [ "network-online.target" ];
      serviceConfig = {
        CacheDirectory = "blocky";
        RestartSec = "10s";
      };
    };

    # Keep systemd-resolved for tailscale split DNS; point it at blocky's
    # LAN listener instead of loopback (where resolved itself listens).
    services.resolved.enable = true;
    networking.nameservers = [ host.ip.lan ];

    networking.firewall.allowedUDPPorts = [ 53 ];
    networking.firewall.allowedTCPPorts = [
      53
      4000
    ];
  };
}
