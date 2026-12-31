{
  config,
  lib,
  pkgs,
  hostConfig,
  ...
}:

let
  cfg = config.homelab.hermes-vm;

  host = hostConfig.hosts.${config.networking.hostName};
  luffy = hostConfig.hosts.luffy;

  tap = "vm-hermes";
  hostAddress = "10.77.0.1";
  vmAddress = "10.77.0.2";
  prefixLength = 30;
  mac = "52:54:00:77:00:02";

  stateDir = "/data/vm/hermes";
  disk = "${stateDir}/disk.qcow2";
  runtimeDir = "/run/hermes-vm";

  # Everything that is not the public internet. The VM may not open
  # connections to any of these, which also covers this host's own addresses.
  blockedDestinations = [
    "0.0.0.0/8"
    "10.0.0.0/8"
    "100.64.0.0/10"
    "127.0.0.0/8"
    "169.254.0.0/16"
    "172.16.0.0/12"
    "192.168.0.0/16"
    "224.0.0.0/4"
    "240.0.0.0/4"
  ];

  console = pkgs.writeShellScriptBin "hermes-vm-console" ''
    echo "Serial console of the Hermes VM. Press Ctrl-] to detach." >&2
    exec ${pkgs.socat}/bin/socat -,raw,echo=0,escape=0x1d UNIX-CONNECT:${runtimeDir}/console.sock
  '';

  shutdown = pkgs.writeShellScript "hermes-vm-shutdown" ''
    echo system_powerdown | ${pkgs.socat}/bin/socat - UNIX-CONNECT:${runtimeDir}/monitor.sock || exit 0
    # Wait for the guest to power off; systemd kills QEMU after TimeoutStopSec.
    ${pkgs.coreutils}/bin/tail --pid="$MAINPID" -f /dev/null
  '';
in
{
  options.homelab.hermes-vm = {
    enable = lib.mkEnableOption "QEMU VM running the Hermes agent";

    cores = lib.mkOption {
      type = lib.types.ints.positive;
      default = 2;
      description = "Number of virtual CPUs.";
    };

    memory = lib.mkOption {
      type = lib.types.ints.positive;
      default = 8192;
      description = "Memory in MiB.";
    };

    webappPort = lib.mkOption {
      type = lib.types.port;
      default = 9120;
      description = "Port of the Hermes Webapp, forwarded from this host to the VM for Traefik.";
    };
  };

  config = lib.mkIf cfg.enable {
    users.users.hermes-vm = {
      isSystemUser = true;
      group = "hermes-vm";
      extraGroups = [ "kvm" ];
    };
    users.groups.hermes-vm = { };

    environment.systemPackages = [ console ];

    systemd.tmpfiles.rules = [
      "d /data/vm 0755 root root - -"
      "d ${stateDir} 0750 hermes-vm hermes-vm - -"
      # Disable btrfs copy-on-write for the disk image.
      "h ${stateDir} - - - - +C"
    ];

    # Point-to-point link between this host and the VM.
    systemd.network.netdevs."20-${tap}" = {
      netdevConfig = {
        Name = tap;
        Kind = "tap";
      };
      tapConfig.User = "hermes-vm";
    };
    systemd.network.networks."20-${tap}" = {
      matchConfig.Name = tap;
      address = [ "${hostAddress}/${toString prefixLength}" ];
      networkConfig = {
        ConfigureWithoutCarrier = true;
        LinkLocalAddressing = "no";
        IPv6AcceptRA = false;
      };
      linkConfig.RequiredForOnline = "no";
    };

    networking.nat = {
      enable = true;
      internalInterfaces = [ tap ];
    };

    # The VM is untrusted: it gets the internet and nothing else. The rules
    # live in the mangle table so they apply to traffic for this host and to
    # forwarded traffic alike, independent of rule order in the filter table.
    networking.firewall.extraCommands = ''
      # From the VM: replies and the public internet only.
      iptables -t mangle -N hermes-vm-out 2>/dev/null || true
      iptables -t mangle -F hermes-vm-out
      iptables -t mangle -A hermes-vm-out ! -s ${vmAddress} -j DROP
      iptables -t mangle -A hermes-vm-out -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN
      ${lib.concatMapStringsSep "\n" (
        net: "iptables -t mangle -A hermes-vm-out -d ${net} -j DROP"
      ) blockedDestinations}
      iptables -t mangle -D PREROUTING -i ${tap} -j hermes-vm-out 2>/dev/null || true
      iptables -t mangle -A PREROUTING -i ${tap} -j hermes-vm-out

      # To the VM: replies and the Webapp from Traefik only.
      iptables -t mangle -N hermes-vm-in 2>/dev/null || true
      iptables -t mangle -F hermes-vm-in
      iptables -t mangle -A hermes-vm-in -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN
      iptables -t mangle -A hermes-vm-in -p tcp -s ${luffy.ip.lan} --dport ${toString cfg.webappPort} -j RETURN
      iptables -t mangle -A hermes-vm-in -j DROP
      iptables -t mangle -D FORWARD -o ${tap} -j hermes-vm-in 2>/dev/null || true
      iptables -t mangle -A FORWARD -o ${tap} -j hermes-vm-in

      iptables -t nat -N hermes-vm-dnat 2>/dev/null || true
      iptables -t nat -F hermes-vm-dnat
      iptables -t nat -A hermes-vm-dnat -p tcp -s ${luffy.ip.lan} -d ${host.ip.lan} --dport ${toString cfg.webappPort} \
        -j DNAT --to-destination ${vmAddress}:${toString cfg.webappPort}
      iptables -t nat -D PREROUTING -j hermes-vm-dnat 2>/dev/null || true
      iptables -t nat -A PREROUTING -j hermes-vm-dnat

      # The VM is IPv4 only.
      ip6tables -t mangle -D PREROUTING -i ${tap} -j DROP 2>/dev/null || true
      ip6tables -t mangle -A PREROUTING -i ${tap} -j DROP
      ip6tables -t mangle -D FORWARD -o ${tap} -j DROP 2>/dev/null || true
      ip6tables -t mangle -A FORWARD -o ${tap} -j DROP
    '';

    networking.firewall.extraStopCommands = ''
      iptables -t mangle -D PREROUTING -i ${tap} -j hermes-vm-out 2>/dev/null || true
      iptables -t mangle -D FORWARD -o ${tap} -j hermes-vm-in 2>/dev/null || true
      iptables -t nat -D PREROUTING -j hermes-vm-dnat 2>/dev/null || true
      ip6tables -t mangle -D PREROUTING -i ${tap} -j DROP 2>/dev/null || true
      ip6tables -t mangle -D FORWARD -o ${tap} -j DROP 2>/dev/null || true
    '';

    systemd.services.hermes-vm = {
      description = "Hermes agent VM";
      wantedBy = [ "multi-user.target" ];
      after = [
        "network.target"
        "firewall.service"
      ];
      # The VM must never run without its firewall rules.
      requires = [ "firewall.service" ];
      unitConfig = {
        ConditionPathExists = disk;
        RequiresMountsFor = stateDir;
      };

      serviceConfig = {
        User = "hermes-vm";
        Group = "hermes-vm";
        RuntimeDirectory = "hermes-vm";
        RuntimeDirectoryMode = "0750";
        ExecStart = lib.concatStringsSep " " [
          "${pkgs.qemu_kvm}/bin/qemu-system-x86_64"
          "-name hermes"
          "-machine q35,accel=kvm"
          "-cpu host"
          "-smp ${toString cfg.cores}"
          "-m ${toString cfg.memory}"
          "-nodefaults"
          "-display none"
          "-drive file=${disk},if=virtio,format=qcow2,cache=none,discard=unmap"
          "-netdev tap,id=net0,ifname=${tap},script=no,downscript=no"
          "-device virtio-net-pci,netdev=net0,mac=${mac}"
          "-device virtio-rng-pci"
          "-serial unix:${runtimeDir}/console.sock,server=on,wait=off"
          "-monitor unix:${runtimeDir}/monitor.sock,server=on,wait=off"
        ];
        ExecStop = shutdown;
        TimeoutStopSec = 120;
        Restart = "on-failure";
        RestartSec = 10;

        NoNewPrivileges = true;
        PrivateTmp = true;
        ProtectHome = true;
        ProtectSystem = "strict";
        ReadWritePaths = [ stateDir ];
      };
    };
  };
}
