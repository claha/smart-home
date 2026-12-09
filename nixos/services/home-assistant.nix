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
    networking.firewall.allowedUDPPorts = [ 1900 ];

    services.home-assistant = {
      enable = true;
      package = pkgs.unstable.home-assistant.overrideAttrs (old: {
        doInstallCheck = false;
      });

      extraPackages = ps: [
        ps.isal
        ps.zlib-ng
      ];

      extraComponents = [
        "androidtv_remote"
        "backblaze_b2"
        "bluetooth"
        "bluetooth_adapters"
        "cast"
        "default_config"
        "device_tracker"
        "esphome"
        "google_translate"
        "homeassistant_hardware"
        "homeassistant_sky_connect"
        "ibeacon"
        "kegtron"
        "met"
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

      openFirewall = true;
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
