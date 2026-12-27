{
  config,
  lib,
  pkgs,
  hokumPackage,
  ...
}:
let
  wallpaper = "${config.home.homeDirectory}/.local/share/brac.jpg";
  dictationChord = "code:66"; # Caps Lock
  powerMenuScript = pkgs.writeShellScript "hypr-power-menu" ''
    printf 'Lock\nLogout\nReboot\nShutdown' | ${pkgs.fuzzel}/bin/fuzzel --dmenu --width 50 --minimal-lines | while read -r choice; do
      case "$choice" in
        Lock) hyprlock ;;
        Logout) hyprctl dispatch exit ;;
        Reboot) systemctl reboot ;;
        Shutdown) systemctl poweroff ;;
      esac
    done
  '';

  # Toggle the internal panel, or watch the lid switch and turn the panel off
  # while an external display is connected.
  displayScript = pkgs.writeShellScriptBin "hypr-display" ''
    set -u

    internal="eDP-1"
    hyprctl="${pkgs.unstable.hyprland}/bin/hyprctl"
    jq="${pkgs.jq}/bin/jq"
    notify="${pkgs.libnotify}/bin/notify-send"

    resolve_instance() {
      if [ -z "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        local runtime_dir signature
        runtime_dir="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
        signature=$(find "$runtime_dir/hypr" -mindepth 1 -maxdepth 1 -type d -printf '%T@ %f\n' 2>/dev/null \
          | sort -rn | head -n1 | cut -d' ' -f2)
        [ -n "$signature" ] && export HYPRLAND_INSTANCE_SIGNATURE="$signature"
      fi
    }

    monitors() {
      resolve_instance
      "$hyprctl" monitors all -j 2>/dev/null
    }

    active_monitors() {
      resolve_instance
      "$hyprctl" monitors -j 2>/dev/null
    }

    panel_disabled() {
      monitors | "$jq" -e --arg internal "$internal" \
        'any(.[]; .name == $internal and .disabled == true)' >/dev/null 2>&1
    }

    external_connected() {
      # Ignore Hyprland's placeholder output; with no real display left it is
      # active, but it must not count as an external monitor.
      active_monitors | "$jq" -e --arg internal "$internal" \
        'any(.[]; .name != $internal and .name != "FALLBACK" and .disabled != true)' >/dev/null 2>&1
    }

    panel_off() {
      resolve_instance
      "$hyprctl" eval 'hl.monitor({output="eDP-1", disabled=true})' >/dev/null 2>&1
    }

    panel_on() {
      resolve_instance
      "$hyprctl" eval 'hl.monitor({output="eDP-1", disabled=false, mode="preferred", position="auto", scale=1})' >/dev/null 2>&1
    }

    lid_state_file() {
      ls /proc/acpi/button/lid/*/state 2>/dev/null | head -n1
    }

    toggle() {
      if panel_disabled; then
        panel_on
        "$notify" -a hypr-display "Laptop screen on" "Internal panel enabled"
      elif external_connected; then
        panel_off
        "$notify" -a hypr-display "Laptop screen off" "Using the external display only"
      else
        "$notify" -a hypr-display "No external display" "Connect a monitor before turning the laptop screen off"
      fi
    }

    watch_lid() {
      local lid_file disabled_by_lid="" seen_first=""
      lid_file=$(lid_state_file)
      if [ -z "$lid_file" ]; then
        echo "hypr-display: no lid switch found" >&2
        exit 1
      fi

      while true; do
        local state
        read -r _ state < "$lid_file" || state=open

        if [ -z "$seen_first" ]; then
          seen_first=1
          # If we start while the lid is already closed with the panel off, treat
          # that state as lid-driven so opening the lid turns the panel back on.
          if [ "$state" = "closed" ] && panel_disabled; then
            disabled_by_lid=1
          fi
        fi

        if ! external_connected && panel_disabled; then
          # Safety net: never leave the machine without a display, e.g. after a
          # manual toggle followed by unplugging the external monitor.
          panel_on
          disabled_by_lid=""
          "$notify" -a hypr-display "Laptop screen on" "External display disconnected"
        elif [ "$state" = "closed" ]; then
          if external_connected && ! panel_disabled; then
            panel_off
            disabled_by_lid=1
            "$notify" -a hypr-display "Laptop screen off" "Using the external display only"
          fi
        elif [ -n "$disabled_by_lid" ] && panel_disabled; then
          # Only undo a panel we turned off ourselves, so a manual toggle stays put.
          panel_on
          disabled_by_lid=""
        fi

        sleep 2
      done
    }

    case "''${1:-toggle}" in
      toggle) toggle ;;
      watch) watch_lid ;;
      off)
        if external_connected; then
          panel_off
        else
          "$notify" -a hypr-display "No external display" "Refusing to turn off the only screen"
          exit 1
        fi
        ;;
      on) panel_on ;;
      status)
        if panel_disabled; then echo "internal panel: off"; else echo "internal panel: on"; fi
        if external_connected; then echo "external display: connected"; else echo "external display: disconnected"; fi
        ;;
      *)
        echo "usage: $0 {toggle|watch|off|on|status}" >&2
        exit 2
        ;;
    esac
  '';
in
{
  imports = [
    ../waybar
    ../fuzzel
  ];

  home = {
    packages = with pkgs; [
      brightnessctl
      wl-clipboard
      cliphist
      bibata-cursors
      libnotify
      displayScript
    ];
    file.".local/share/brac.jpg".source = ./brac.jpg;
    pointerCursor = {
      enable = true;
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Ice";
      size = 24;
    };
  };

  # Home Manager hyprland module: generate the Lua config from Nix settings.
  # systemd is disabled because we start via greetd directly.
  wayland.windowManager.hyprland = {
    enable = true;
    package = pkgs.unstable.hyprland;
    systemd.enable = false;
    configType = "lua";
    settings = {
      terminal = {
        _var = "wezterm";
      };
      menu = {
        _var = "fuzzel";
      };
      browser = {
        _var = "brave";
      };

      monitor = {
        output = "";
        mode = "preferred";
        position = "auto";
        scale = 1.0;
      };

      workspace_rule = [
        {
          workspace = "1";
          monitor = "eDP-1";
        }
        {
          workspace = "2";
          monitor = "eDP-1";
        }
        {
          workspace = "3";
          monitor = "eDP-1";
        }
        {
          workspace = "4";
          monitor = "eDP-1";
        }
        {
          workspace = "5";
          monitor = "eDP-1";
        }
        {
          workspace = "6";
          monitor = "DP-1";
        }
        {
          workspace = "7";
          monitor = "DP-1";
        }
        {
          workspace = "8";
          monitor = "DP-1";
        }
        {
          workspace = "9";
          monitor = "DP-1";
        }
      ];

      config = {
        general = {
          gaps_in = 5;
          gaps_out = 10;
          border_size = 2;
          col = {
            active_border = "rgb(e66100)";
            inactive_border = "rgba(e6610044)";
          };
          resize_on_border = false;
          allow_tearing = false;
          layout = "scrolling";
        };

        input = {
          kb_layout = "se";
          kb_options = "caps:none";
          follow_mouse = 0;
          sensitivity = 0;
          touchpad = {
            natural_scroll = false;
          };
        };

        scrolling = {
          fullscreen_on_one_column = true;
          column_width = 0.5;
          direction = "right";
        };

        decoration = {
          rounding = 4;
          rounding_power = 4;
        };

        binds = {
          hide_special_on_workspace_change = true;
        };

        cursor = {
          inactive_timeout = 1;
        };

        misc = {
          force_default_wallpaper = 0;
          disable_hyprland_logo = true;
          disable_splash_rendering = true;
        };
      };

      window_rule = {
        name = "borderless-tiling";
        match = {
          workspace = "w[t1]";
        };
        border_size = 0;
      };

      bind = [
        # Basic window operations
        {
          _args = [
            "SUPER + F"
            (lib.generators.mkLuaInline "hl.dsp.window.fullscreen()")
          ];
        }
        {
          _args = [
            "SUPER + T"
            (lib.generators.mkLuaInline "hl.dsp.window.float({ action = \"toggle\" })")
          ];
        }
        {
          _args = [
            "SUPER + Return"
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"wezterm\")")
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + Return"
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"herdr-app\")")
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + Q"
            (lib.generators.mkLuaInline "hl.dsp.window.close()")
          ];
        }
        {
          _args = [
            "SUPER + D"
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"fuzzel\")")
          ];
        }
        {
          _args = [
            "SUPER + B"
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"brave\")")
          ];
        }
        {
          _args = [
            "SUPER + M"
            (lib.generators.mkLuaInline "hl.dsp.exit()")
          ];
        }

        # Focus movement
        {
          _args = [
            "SUPER + left"
            (lib.generators.mkLuaInline "hl.dsp.focus({ direction = \"left\" })")
          ];
        }
        {
          _args = [
            "SUPER + right"
            (lib.generators.mkLuaInline "hl.dsp.focus({ direction = \"right\" })")
          ];
        }
        {
          _args = [
            "SUPER + up"
            (lib.generators.mkLuaInline "hl.dsp.focus({ direction = \"up\" })")
          ];
        }
        {
          _args = [
            "SUPER + down"
            (lib.generators.mkLuaInline "hl.dsp.focus({ direction = \"down\" })")
          ];
        }

        # Workspace navigation
        {
          _args = [
            "SUPER + Tab"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = \"e+1\" })")
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + Tab"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = \"e-1\" })")
          ];
        }
        {
          _args = [
            "SUPER + CTRL + Tab"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = \"previous\" })")
          ];
        }

        # Special workspace
        {
          _args = [
            "SUPER + S"
            (lib.generators.mkLuaInline "hl.dsp.workspace.toggle_special(\"scratchpad\")")
          ];
        }
        {
          _args = [
            "SUPER + ALT + S"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = \"special:scratchpad\" })")
          ];
        }

        # Lock and clipboard
        {
          _args = [
            "SUPER + L"
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"hyprlock\")")
          ];
        }
        {
          _args = [
            "SUPER + V"
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"cliphist list | fuzzel --dmenu --width 100 | cliphist decode | wl-copy\")")
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + P"
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"${powerMenuScript}\")")
          ];
        }

        # Toggle the laptop panel (internal screen) on and off
        {
          _args = [
            "SUPER + P"
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"${lib.getExe displayScript} toggle\")")
          ];
        }
        {
          _args = [
            "XF86Display"
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"${lib.getExe displayScript} toggle\")")
          ];
        }

        # Workspace switching (1-9)
        {
          _args = [
            "SUPER + 1"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 1 })")
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + 1"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 1 })")
          ];
        }
        {
          _args = [
            "SUPER + 2"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 2 })")
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + 2"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 2 })")
          ];
        }
        {
          _args = [
            "SUPER + 3"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 3 })")
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + 3"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 3 })")
          ];
        }
        {
          _args = [
            "SUPER + 4"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 4 })")
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + 4"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 4 })")
          ];
        }
        {
          _args = [
            "SUPER + 5"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 5 })")
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + 5"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 5 })")
          ];
        }
        {
          _args = [
            "SUPER + 6"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 6 })")
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + 6"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 6 })")
          ];
        }
        {
          _args = [
            "SUPER + 7"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 7 })")
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + 7"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 7 })")
          ];
        }
        {
          _args = [
            "SUPER + 8"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 8 })")
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + 8"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 8 })")
          ];
        }
        {
          _args = [
            "SUPER + 9"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 9 })")
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + 9"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 9 })")
          ];
        }

        # Mouse binds
        {
          _args = [
            "SUPER + ALT_L"
            (lib.generators.mkLuaInline "hl.dsp.window.resize()")
            { mouse = true; }
          ];
        }

        # Dictation
        {
          _args = [
            dictationChord
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"hex dictation start\")")
          ];
        }
        {
          _args = [
            dictationChord
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"hex dictation stop\")")
            { release = true; }
          ];
        }

        # Media keys
        {
          _args = [
            "XF86AudioRaiseVolume"
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 1%+\")")
            {
              locked = true;
              repeating = true;
            }
          ];
        }
        {
          _args = [
            "XF86AudioLowerVolume"
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"wpctl set-volume @DEFAULT_AUDIO_SINK@ 1%-\")")
            {
              locked = true;
              repeating = true;
            }
          ];
        }
        {
          _args = [
            "XF86AudioMute"
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle\")")
            {
              locked = true;
              repeating = true;
            }
          ];
        }
        {
          _args = [
            "XF86AudioMicMute"
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle\")")
            {
              locked = true;
              repeating = true;
            }
          ];
        }
        {
          _args = [
            "XF86MonBrightnessUp"
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"brightnessctl -e4 -n2 set 1%+\")")
            {
              locked = true;
              repeating = true;
            }
          ];
        }
        {
          _args = [
            "XF86MonBrightnessDown"
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"brightnessctl -e4 -n2 set 1%-\")")
            {
              locked = true;
              repeating = true;
            }
          ];
        }

        # Resize binds using hyprctl
        {
          _args = [
            "SUPER + ALT + right"
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"hyprctl dispatch resizeactive 5 0\")")
            { repeating = true; }
          ];
        }
        {
          _args = [
            "SUPER + ALT + left"
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"hyprctl dispatch resizeactive -5 0\")")
            { repeating = true; }
          ];
        }
        {
          _args = [
            "SUPER + ALT + up"
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"hyprctl dispatch resizeactive 0 5\")")
            { repeating = true; }
          ];
        }
        {
          _args = [
            "SUPER + ALT + down"
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"hyprctl dispatch resizeactive 0 -5\")")
            { repeating = true; }
          ];
        }
      ];
    };

    extraConfig = ''
      -- Workspaces 1-5 follow the primary display: the external monitor when it
      -- is connected, otherwise the laptop panel. Workspaces 6-9 stay on the
      -- laptop as its leftover block.
      local internal_monitor = "eDP-1"
      local external_monitor = "DP-1"

      local function external_present()
        return hl.get_monitor(external_monitor) ~= nil
      end

      local last_external = external_present()

      local function move_workspace_to(id, monitor_name)
        if not hl.get_monitor(monitor_name) then
          return
        end
        local workspace = hl.get_workspace(tostring(id))
        if workspace and workspace.monitor and workspace.monitor.name ~= monitor_name then
          hl.dispatch(hl.dsp.workspace.move({ workspace = tostring(id), monitor = monitor_name }))
        end
      end

      -- The workspace with the most recently focused window in the 1-5 block.
      local function recent_primary_workspace()
        local best, best_focus = nil, nil
        for _, window in ipairs(hl.get_windows()) do
          local workspace = window.workspace
          local id = workspace and workspace.id
          local focus = window.focus_history_id
          if id and id >= 1 and id <= 5 and focus and (not best_focus or focus < best_focus) then
            best = id
            best_focus = focus
          end
        end
        return best
      end

      local function apply_workspace_layout()
        local external = external_present()
        local lost_external = last_external and not external
        local gained_external = not last_external and external
        local primary = external and external_monitor or internal_monitor

        -- When the external appears, show the workspace with the user's latest window.
        local carry_workspace = gained_external and recent_primary_workspace() or nil

        for i = 1, 5 do
          hl.workspace_rule({
            workspace = tostring(i),
            monitor = primary,
            default = i == 1,
          })
          move_workspace_to(i, primary)
        end

        for i = 6, 9 do
          hl.workspace_rule({
            workspace = tostring(i),
            monitor = external and internal_monitor or external_monitor,
            default = false,
          })
          if external then
            move_workspace_to(i, internal_monitor)
          end
        end

        -- Keep each monitor on a workspace from its own block.
        local external_output = hl.get_monitor(external_monitor)
        if external_output then
          if gained_external and carry_workspace and carry_workspace >= 1 and carry_workspace <= 5 then
            external_output:set_workspace(tostring(carry_workspace))
            -- Hyprland finishes assigning the new monitor's initial workspace
            -- after this event fires, so reassert the carried workspace shortly.
            hl.timer(function()
              local output = hl.get_monitor(external_monitor)
              if output then
                output:set_workspace(tostring(carry_workspace))
              end
            end, { timeout = 200, type = "oneshot" })
          else
            local active = external_output.active_workspace
            local active_id = active and active.id
            if not active_id or active_id < 1 or active_id > 5 then
              external_output:set_workspace("1")
            end
          end
        end

        local internal_output = hl.get_monitor(internal_monitor)
        if internal_output and external then
          local active = internal_output.active_workspace
          local active_id = active and active.id
          if not active_id or active_id < 6 or active_id > 9 then
            internal_output:set_workspace("6")
          end
        elseif internal_output and lost_external then
          -- Coming back to the laptop: show the latest primary workspace.
          local target = recent_primary_workspace() or 1
          internal_output:set_workspace(tostring(target))
        end

        last_external = external
      end

      hl.on("hyprland.start", apply_workspace_layout)
      hl.on("monitor.added", apply_workspace_layout)
      hl.on("monitor.removed", apply_workspace_layout)
      hl.on("config.reloaded", apply_workspace_layout)

      hl.on("hyprland.start", function()
        hl.exec_cmd("${pkgs.hyprpaper}/bin/hyprpaper &")
        hl.exec_cmd("${pkgs.hypridle}/bin/hypridle &")
        hl.exec_cmd("${hokumPackage}/bin/hokum service &")
        hl.exec_cmd("${pkgs.wl-clipboard}/bin/wl-paste --watch ${pkgs.cliphist}/bin/cliphist store &")
        hl.exec_cmd("${pkgs.hyprlock}/bin/hyprlock &")
      end)
    '';
  };

  services.hyprpaper = {
    enable = true;
    settings = {
      splash = false;
      wallpaper = [
        {
          monitor = "";
          path = wallpaper;
        }
      ];
    };
  };

  programs.hyprlock = {
    enable = true;
    settings = {
      general = {
        hide_cursor = true;
      };
      background = [
        {
          path = "${wallpaper}";
          blur_passes = 3;
          blur_size = 8;
        }
      ];
      input-field = {
        outer_color = "rgb(230, 97, 0)";
      };
    };
  };

  services.hypridle = {
    enable = true;
    settings = {
      general = {
        lock_cmd = "pidof hyprlock || hyprlock";
        before_sleep_cmd = "loginctl lock-session";
        after_sleep_cmd = "hyprctl dispatch dpms on";
      };

      listener = [
        {
          timeout = 900;
          on-timeout = "hyprlock";
        }
        {
          timeout = 1200;
          on-timeout = "hyprctl dispatch dpms off";
          on-resume = "hyprctl dispatch dpms on";
        }
      ];
    };
  };

  # When the lid closes and an external display is connected, turn the internal
  # panel off so windows stay on the external monitor. Turn it back on when the
  # lid opens. Suspending without an external display is left to systemd-logind.
  systemd.user.services.hypr-display = {
    Unit = {
      Description = "Turn the laptop panel off while the lid is closed with an external display";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${lib.getExe displayScript} watch";
      Restart = "always";
      RestartSec = 2;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
