{ lib, pkgs, ... }:

let
  micScript = pkgs.writeShellScript "waybar-mic" ''
    mic_mute=$(${pkgs.pipewire}/bin/pw-dump | ${pkgs.jq}/bin/jq -r '[.[] | select(.info.props."media.class" == "Audio/Source") | .info.params.Props[0].mute] | if any then "muted" else "on" end')
    if [ "$mic_mute" = "muted" ]; then
      echo '{"text": "󰍭", "tooltip": "Microphone muted", "class": "muted"}'
    else
      echo '{"text": "󰍬", "tooltip": "Microphone on", "class": "on"}'
    fi
  '';

  barBase = {
    layer = "top";
    position = "top";
    height = 36;
    margin-top = 8;
    margin-left = 10;
    margin-right = 10;
    spacing = 0;
  };

  workspaces = {
    format = "{id}";
    all-outputs = false;
  };

  # Always show the primary block (1-5) on whichever monitor is primary.
  workspacesPrimary = workspaces // {
    persistent-workspaces = {
      "eDP-1" = [
        1
        2
        3
        4
        5
      ];
      "DP-1" = [
        1
        2
        3
        4
        5
      ];
    };
  };

  moduleSettings = {
    "custom/microphone" = {
      exec = micScript;
      interval = 2;
      return-type = "json";
    };

    "clock" = {
      format = "{:%H:%M %A, %d %b %Y}";
      tooltip = false;
    };

    "hyprland/workspaces" = workspaces;

    "pulseaudio" = {
      format = "{icon} {volume}%";
      format-muted = "󰝟";
      format-icons = {
        default = [
          "󰕿"
          "󰖀"
          "󰕾"
        ];
      };
    };

    "network" = {
      format-wifi = "󰖩";
      format-disconnected = "󰖪";
      tooltip-format = "{essid}";
    };

    "battery" = {
      format = "{icon} {capacity}%";
      format-icons = [
        "󰁺"
        "󰁼"
        "󰁾"
        "󰂀"
        "󰁹"
      ];
    };

    "tray" = {
      icon-size = 16;
      spacing = 10;
    };
  };

  fullBar =
    output:
    barBase
    // {
      output = [ output ];
      modules-left = [ "clock" ];
      modules-center = [ "hyprland/workspaces" ];
      modules-right = [
        "pulseaudio"
        "custom/microphone"
        "network"
        "battery"
        "tray"
      ];
    }
    // moduleSettings
    // {
      "hyprland/workspaces" = workspacesPrimary;
    };

  workspacesBar =
    output:
    barBase
    // {
      output = [ output ];
      modules-center = [ "hyprland/workspaces" ];
    }
    // moduleSettings;

  # Used when no external display is connected: one complete bar on the laptop.
  laptopConfig = pkgs.writeText "waybar-laptop.json" (builtins.toJSON [ (fullBar "eDP-1") ]);

  # Used whenever an external display is connected: the complete bar (clock and
  # tray included) lives on the external display, the laptop gets workspaces only.
  externalConfig = pkgs.writeText "waybar-external.json" (
    builtins.toJSON [
      (fullBar "DP-1")
      (workspacesBar "eDP-1")
    ]
  );

  waybarDisplay = pkgs.writeShellScriptBin "waybar-display" ''
    set -u

    internal="eDP-1"
    hyprctl="${pkgs.unstable.hyprland}/bin/hyprctl"
    jq="${pkgs.jq}/bin/jq"
    waybar="${pkgs.waybar}/bin/waybar"
    style="${./style.css}"
    laptop_config="${laptopConfig}"
    external_config="${externalConfig}"
    state_dir="''${XDG_RUNTIME_DIR:-/tmp}/waybar-display"
    config_link="$state_dir/config.json"

    resolve_instance() {
      if [ -z "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        local runtime_dir signature
        runtime_dir="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
        signature=$(find "$runtime_dir/hypr" -mindepth 1 -maxdepth 1 -type d -printf '%T@ %f\n' 2>/dev/null \
          | sort -rn | head -n1 | cut -d' ' -f2)
        [ -n "$signature" ] && export HYPRLAND_INSTANCE_SIGNATURE="$signature"
      fi
    }

    resolve_wayland_display() {
      if [ -z "''${WAYLAND_DISPLAY:-}" ]; then
        local runtime_dir socket
        runtime_dir="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
        socket=$(find "$runtime_dir" -maxdepth 1 -type s -name 'wayland-*' 2>/dev/null | head -n1)
        [ -n "$socket" ] && export WAYLAND_DISPLAY="$(basename "$socket")"
      fi
    }

    monitors() {
      resolve_instance
      "$hyprctl" monitors -j 2>/dev/null
    }

    external_enabled() {
      monitors | "$jq" -e --arg internal "$internal" \
        'any(.[]; .name != $internal and .name != "FALLBACK" and .disabled != true)' >/dev/null 2>&1
    }

    # Point the stable config link at the right config. Returns 0 when the
    # target changed, 1 when it was already correct.
    update_link() {
      local target
      if external_enabled; then
        target="$external_config"
      else
        target="$laptop_config"
      fi

      mkdir -p "$state_dir"
      if [ "$(readlink "$config_link" 2>/dev/null)" = "$target" ]; then
        return 1
      fi

      ln -sfn "$target" "$config_link"
      return 0
    }

    start_waybar() {
      resolve_wayland_display
      "$waybar" -c "$config_link" -s "$style" &
    }

    waybar_running() {
      pgrep -f -- "$waybar" >/dev/null 2>&1
    }

    stop_waybar() {
      pkill -f -- "$waybar" 2>/dev/null || true
      local _
      for _ in $(seq 1 20); do
        waybar_running || return 0
        sleep 0.1
      done
    }

    watch() {
      local first_run=1 link_changed
      while true; do
        resolve_instance
        resolve_wayland_display
        if update_link; then
          link_changed=1
        else
          link_changed=0
        fi

        if [ "$first_run" = 1 ] || [ "$link_changed" = 1 ]; then
          first_run=0
          stop_waybar
          start_waybar
        elif ! waybar_running; then
          start_waybar
        fi
        sleep 2
      done
    }

    case "''${1:-watch}" in
      watch) watch ;;
      start)
        resolve_instance
        resolve_wayland_display
        update_link || true
        start_waybar
        ;;
      status)
        if external_enabled; then
          echo "layout: external"
        else
          echo "layout: laptop"
        fi
        echo "config: $(readlink "$config_link" 2>/dev/null || echo none)"
        ;;
      *)
        echo "usage: $0 {watch|start|status}" >&2
        exit 2
        ;;
    esac
  '';
in
{
  home.packages = [
    pkgs.waybar
    waybarDisplay
  ];

  systemd.user.services.waybar-display = {
    Unit = {
      Description = "Waybar with one clock/tray bar that follows the external display";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${lib.getExe waybarDisplay} watch";
      Restart = "always";
      RestartSec = 2;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
