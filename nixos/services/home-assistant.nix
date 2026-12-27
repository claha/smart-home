{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.homelab.home-assistant;
in
{
  options.homelab.home-assistant = {
    enable = lib.mkEnableOption "Home Assistant";
  };

  config = lib.mkIf cfg.enable {
    networking.firewall.allowedTCPPorts = [ 8123 ];
    networking.firewall.allowedUDPPorts = [ 1900 ];

    services.home-assistant = {
      enable = true;
      package =
        (pkgs.unstable.home-assistant.override {
          packageOverrides = self: super: {
            aiontfy = super.aiontfy.overridePythonAttrs (old: {
              patches = (old.patches or [ ]) ++ [
                ./patches/aiontfy-empty-error-body.patch
              ];
            });
            python-roborock = super.python-roborock.overridePythonAttrs (_: {
              dontCheckRuntimeDeps = true;
            });
          };
        }).overrideAttrs
          (old: {
            doInstallCheck = false;
          });

      extraPackages = ps: [
        ps.isal
        ps.zlib-ng
        # Avanza Stock custom integration (manifest pins pyavanza==0.9.0)
        (ps.buildPythonPackage rec {
          pname = "pyavanza";
          version = "0.9.0";
          format = "wheel";

          src = pkgs.fetchurl {
            url = "https://files.pythonhosted.org/packages/9b/1c/4393c24deb29d973f9df03f5788da6666f5430116b60e9da0200dd6aa062/pyavanza-0.9.0-py3-none-any.whl";
            hash = "sha256-c6ihoNj1m14fDKXP2981wHK8l5yHjnSXP2+6u8lSr1Q=";
          };

          propagatedBuildInputs = [ ps.aiohttp ];
          doCheck = false;
        })
      ];

      extraComponents = [
        "androidtv_remote"
        "backblaze_b2"
        "bluetooth"
        "bluetooth_adapters"
        "cast"
        "default_config"
        "device_tracker"
        "downloader"
        "esphome"
        "file"
        "google_translate"
        "homeassistant_hardware"
        "homeassistant_sky_connect"
        "ibeacon"
        "kegtron"
        "met"
        "ntfy"
        "open_router"
        "oralb"
        "private_ble_device"
        "radio_browser"
        "roborock"
        "sonos"
        "switchbot"
        "tibber"
        "upnp"
        "usb"
        "wyoming"
        "zha"
      ];

      openFirewallForComponents = true;

      config = {
        default_config = { };
        automation = "!include automations.yaml";

        sonos.media_player.hosts = [
          "192.168.1.44"
          "192.168.1.167"
        ];

        logger = {
          default = "warning";
        };

        homeassistant = {
          name = "Home";
          latitude = "!secret latitude";
          longitude = "!secret longitude";
          unit_system = "metric";
          temperature_unit = "C";
          time_zone = "Europe/Stockholm";
          country = "SE";
          currency = "SEK";
        };
      };
    };
  };
}
