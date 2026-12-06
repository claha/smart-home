{
  config,
  lib,
  ...
}:

let
  cfg = config.homelab.logging;
in
{
  options.homelab.logging = {
    enable = lib.mkEnableOption "remote syslog collection";

    retentionDays = lib.mkOption {
      type = lib.types.ints.positive;
      default = 30;
      description = "How many days of remote syslog files to keep.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.rsyslogd = {
      enable = true;
      extraConfig = ''
        # Remote syslog rule set. Keeping remote messages out of the
        # default rules avoids duplicating them in /var/log/messages.
        $RuleSet remote

        # Known-harmless Ruckus noise: meshd complains about a controller
        # connection when mesh is disabled. The R310 does not support mesh.
        if $msg contains 'send_controller_config line: 96 Controller connecting error' then stop

        # One file per host and program:
        #   /var/log/remote/<hostname>/<program>.log
        $template RemoteLogs,"/var/log/remote/%HOSTNAME%/%PROGRAMNAME%.log"
        # Ruckus writes the UTC hour but labels it +01:00. Use the receive
        # time on this server instead, so all log lines match Eren.
        $template RemoteFormat,"%timegenerated:::date-rfc3339% %HOSTNAME% %syslogtag%%msg%\n"
        $FileCreateMode 0644
        $DirCreateMode 0755
        *.* ?RemoteLogs;RemoteFormat
        & stop

        # Local journal messages keep using the default rule set.
        $RuleSet RSYSLOG_DefaultRuleset

        # Receive syslog from network devices (Ruckus APs, switches, etc.).
        $ModLoad imudp
        $InputUDPServerBindRuleset remote
        $UDPServerRun 514
        $ModLoad imtcp
        $InputTCPServerBindRuleset remote
        $InputTCPServerRun 514
      '';
    };

    systemd.tmpfiles.rules = [
      "d /var/log/remote 0755 root root -"
    ];

    services.logrotate.settings.remoteSyslog = {
      files = [ "/var/log/remote/*/*.log" ];
      frequency = "daily";
      rotate = cfg.retentionDays;
      compress = true;
      copytruncate = true;
      missingok = true;
      notifempty = true;
    };

    # The APs and switch are on the normal LAN, not Tailscale.
    networking.firewall.interfaces.eno1 = {
      allowedUDPPorts = [ 514 ];
      allowedTCPPorts = [ 514 ];
    };
  };
}
