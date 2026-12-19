{
  config,
  lib,
  pkgs,
  hostConfig,
  ...
}:

let
  cfg = config.homelab.gatus;
  domain = config.homelab.domain;
  hosts = lib.filterAttrs (name: host: host.user != "claes") hostConfig.hosts;

  naruto = hostConfig.hosts.naruto.ip.lan;
  luffy = hostConfig.hosts.luffy.ip.lan;
  eren = hostConfig.hosts.eren.ip.lan;

  # Servers that are monitored per host (services, sshd, agents, ...)
  servers = {
    inherit naruto luffy eren;
  };

  # Every endpoint alerts through ntfy
  mkEndpoint = endpoint: endpoint // { alerts = [ { type = "ntfy"; } ]; };

  # Plain "is the port open" check
  mkTcpEndpoint =
    {
      name,
      group,
      host,
      port,
      interval ? "15m",
    }:
    mkEndpoint {
      inherit name group interval;
      url = "tcp://${host}:${toString port}";
      conditions = [ "[CONNECTED] == true" ];
    };

  tailscaleEndpoints = lib.mapAttrsToList (
    name: host:
    mkEndpoint {
      name = name;
      group = "Tailscale";
      url = "icmp://${host.ip.tailscale}";
      interval = "5m";
      conditions = [
        "[CONNECTED] == true"
      ];
    }
  ) hosts;

  lanEndpoints = lib.mapAttrsToList (
    name: host:
    mkEndpoint {
      name = name;
      group = "LAN";
      url = "icmp://${host.ip.lan}";
      interval = "5m";
      conditions = [
        "[CONNECTED] == true"
      ];
    }
  ) hosts;

  domainEndpoints = [
    (mkEndpoint {
      name = domain;
      group = "Domain";
      url = "https://${domain}";
      interval = "1h";
      conditions = [
        "[CERTIFICATE_EXPIRATION] > 240h"
      ];
    })
  ];

  serviceEndpoints = map mkEndpoint [
    {
      name = "Audiobookshelf";
      group = "Service";
      url = "https://audiobookshelf.${domain}/healthcheck";
      interval = "15m";
      conditions = [
        "[STATUS] == 200"
        "[BODY] == OK"
      ];
    }
    {
      name = "Blocky Blocklists";
      group = "Service";
      url = "http://localhost:4000/api/stats";
      interval = "30m";
      conditions = [
        "[STATUS] == 200"
        "[BODY].lists.denylist.ads > 0"
        "[BODY].lists.denylist.malware > 0"
      ];
    }
    {
      name = "Blocky Blocklists (luffy)";
      group = "Service";
      url = "http://${luffy}:4000/api/stats";
      interval = "30m";
      conditions = [
        "[STATUS] == 200"
        "[BODY].lists.denylist.ads > 0"
        "[BODY].lists.denylist.malware > 0"
      ];
    }
    {
      name = "Jellyfin";
      group = "Service";
      url = "https://jellyfin.${domain}/health";
      interval = "15m";
      conditions = [
        "[STATUS] == 200"
        "[BODY] == Healthy"
      ];
    }
    {
      name = "Immich";
      group = "Service";
      url = "https://immich.${domain}/api/server/ping";
      interval = "15m";
      conditions = [
        "[STATUS] == 200"
        "[BODY].res == pong"
      ];
    }
    {
      name = "RustFS";
      group = "Service";
      url = "https://rustfs.${domain}/health/ready";
      interval = "15m";
      conditions = [
        "[STATUS] == 200"
        "[BODY].ready == true"
      ];
    }
    {
      name = "Pocket ID";
      group = "Service";
      url = "https://id.${domain}/healthz";
      interval = "15m";
      conditions = [
        "[STATUS] == 204"
      ];
    }
    {
      name = "Beszel";
      group = "Service";
      url = "https://beszel.${domain}/api/health";
      interval = "15m";
      conditions = [
        "[STATUS] == 200"
        "[BODY].code == 200"
      ];
    }
    {
      name = "Ntfy";
      group = "Service";
      url = "https://ntfy.${domain}/v1/health";
      interval = "15m";
      conditions = [
        "[STATUS] == 200"
        "[BODY].healthy == true"
      ];
    }
    {
      name = "Memos";
      group = "Service";
      url = "https://memos.${domain}/healthz";
      interval = "15m";
      conditions = [
        "[STATUS] == 200"
      ];
    }
    {
      name = "Karakeep";
      group = "Service";
      url = "https://karakeep.${domain}/api/health";
      interval = "15m";
      conditions = [
        "[STATUS] == 200"
        "[BODY].status == ok"
      ];
    }
    {
      name = "Vikunja";
      group = "Service";
      url = "https://vikunja.${domain}/api/v1/info";
      interval = "15m";
      conditions = [
        "[STATUS] == 200"
      ];
    }
    {
      name = "Gatus";
      group = "Service";
      url = "https://gatus.${domain}/health";
      interval = "15m";
      conditions = [
        "[STATUS] == 200"
        "[BODY].status == UP"
      ];
    }
    {
      name = "Home-Assistant";
      group = "Service";
      url = "https://home-assistant.${domain}/api/";
      interval = "15m";
      headers.Authorization = "Bearer \${HOME_ASSISTANT_TOKEN}";
      conditions = [
        "[STATUS] == 200"
        "[BODY].message == API running."
      ];
    }
    {
      name = "Homepage";
      group = "Service";
      url = "https://homepage.${domain}/";
      interval = "15m";
      conditions = [
        "[STATUS] == 200"
      ];
    }
    {
      name = "IT-Tools";
      group = "Service";
      url = "https://ittools.${domain}/";
      interval = "15m";
      conditions = [
        "[STATUS] == 200"
      ];
    }
    {
      name = "Music-Assistant";
      group = "Service";
      url = "https://musicassistant.${domain}/";
      interval = "15m";
      conditions = [
        "[STATUS] == 200"
      ];
    }
    {
      name = "Pinchflat";
      group = "Service";
      url = "https://pinchflat.${domain}/";
      interval = "15m";
      conditions = [
        "[STATUS] == 200"
      ];
    }
    {
      name = "Traefik";
      group = "Service";
      url = "http://${luffy}:8083/ping";
      interval = "5m";
      conditions = [
        "[STATUS] == 200"
        "[BODY] == OK"
      ];
    }
    {
      name = "Forgejo";
      group = "Service";
      url = "https://forgejo.${domain}/api/healthz";
      interval = "15m";
      conditions = [
        "[STATUS] == 200"
        "[BODY].status == pass"
      ];
    }
    {
      name = "Bambuddy";
      group = "Service";
      url = "https://bambuddy.${domain}/health";
      interval = "15m";
      conditions = [
        "[STATUS] == 200"
        "[BODY].status == healthy"
      ];
    }
    {
      name = "Ollama";
      group = "Service";
      url = "http://${eren}:11434/";
      interval = "15m";
      conditions = [
        "[STATUS] == 200"
        "[BODY] == Ollama is running"
      ];
    }
  ];

  # Resolve the homelab domain through each Blocky instance
  dnsEndpoints = map mkEndpoint [
    {
      name = "Blocky (naruto)";
      group = "DNS";
      url = naruto;
      interval = "5m";
      dns = {
        query-name = domain;
        query-type = "A";
      };
      conditions = [ "[DNS_RCODE] == NOERROR" ];
    }
    {
      name = "Blocky (luffy)";
      group = "DNS";
      url = luffy;
      interval = "5m";
      dns = {
        query-name = domain;
        query-type = "A";
      };
      conditions = [ "[DNS_RCODE] == NOERROR" ];
    }
  ];

  # OpenCode and T3 Code web UIs, routed per host through Traefik
  devToolEndpoints = lib.concatMap (
    host:
    map mkEndpoint [
      {
        name = "OpenCode (${host})";
        group = "Dev Tools";
        url = "https://opencode-${host}.${domain}/";
        interval = "15m";
        conditions = [ "[STATUS] == 200" ];
      }
      {
        name = "T3 Code (${host})";
        group = "Dev Tools";
        url = "https://t3code-${host}.${domain}/";
        interval = "15m";
        conditions = [ "[STATUS] == 200" ];
      }
    ]
  ) (lib.attrNames servers);

  tcpEndpoints = map mkTcpEndpoint [
    {
      name = "Forgejo SSH";
      group = "TCP";
      host = eren;
      port = 2222;
    }
    {
      name = "Piper TTS (en)";
      group = "TCP";
      host = eren;
      port = 10200;
    }
    {
      name = "Piper TTS (sv)";
      group = "TCP";
      host = eren;
      port = 10201;
    }
    {
      name = "Piper TTS (hal)";
      group = "TCP";
      host = eren;
      port = 10202;
    }
    {
      name = "Whisper STT (en)";
      group = "TCP";
      host = eren;
      port = 10300;
    }
    {
      name = "openWakeWord";
      group = "TCP";
      host = eren;
      port = 10400;
    }
    {
      name = "rsyslog";
      group = "TCP";
      host = eren;
      port = 514;
    }
  ];

  # sshd and Beszel agent on every server
  hostTcpEndpoints = lib.concatLists (
    lib.mapAttrsToList (name: ip: [
      (mkTcpEndpoint {
        name = "SSH (${name})";
        group = "TCP";
        host = ip;
        port = 22;
      })
      (mkTcpEndpoint {
        name = "Beszel agent (${name})";
        group = "TCP";
        host = ip;
        port = 45876;
      })
    ]) servers
  );
in
{
  options.homelab.gatus = {
    enable = lib.mkEnableOption "Gatus status page";
  };

  config = lib.mkIf cfg.enable {
    services.gatus = {
      enable = true;
      environmentFile = config.age.secrets.home-assistant-token.path;
      openFirewall = true;
      settings = {
        storage = {
          type = "sqlite";
          path = "/var/lib/gatus/data.db";
          caching = true;
          maximum-number-of-results = 1000;
          maximum-number-of-events = 200;
        };
        alerting = {
          ntfy = {
            url = "https://ntfy.${domain}";
            topic = "gatus";
            priority = 3;
            default-alert = {
              enabled = true;
              failure-threshold = 3;
              success-threshold = 3;
              send-on-resolved = true;
              # Re-send while an endpoint stays down; otherwise Gatus alerts only once per outage
              minimum-reminder-interval = "24h";
            };
          };
        };
        endpoints =
          tailscaleEndpoints
          ++ lanEndpoints
          ++ domainEndpoints
          ++ serviceEndpoints
          ++ dnsEndpoints
          ++ devToolEndpoints
          ++ tcpEndpoints
          ++ hostTcpEndpoints;
      };
    };

    systemd.services.gatus.serviceConfig.AmbientCapabilities = "CAP_NET_RAW";
  };
}
