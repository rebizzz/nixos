_: {
  flake.modules.homeManager.noctalia = {
    config,
    lib,
    ...
  }: let
    homeDir = config.home.homeDirectory;
    wallpapersDir = "${homeDir}/Pictures/Wallpapers";
    defaultWallpaper = "${wallpapersDir}/nature/night_arctic.jpg";

    mkCapsuleGroup = id: accordion: accordion_direction: members: {
      inherit id accordion accordion_direction members;
      enabled = true;
      border_width = 1.0;
      fill = "surface_container";
      opacity = 1.0;
      padding = 6.0;
    };
    mkStaticGroup = id: mkCapsuleGroup id false "end";
    mkAccordionGroup = id: mkCapsuleGroup id true "start";

    # Keep accordion anchors fixed-width (peek = false) so moving onto unfolded
    # members never shrinks the capsule and drops hover.
    mkStaticWidget = type: extra:
      {
        inherit type;
        peek = false;
        show_label = false;
      }
      // extra;
    mkPeekWidget = type: extra:
      {
        inherit type;
        peek = true;
        glyph_position = "after";
      }
      // extra;
  in {
    programs.noctalia = {
      enable = true;
      systemd.enable = true;

      settings = {
        plugins = {
          enabled = [
            "noctalia/privacy-indicator"
            "noctalia/screen_recorder"
            "aristides/udiskie"
            "yuuto/calculator"
            "avivbintangaringga/nix-monitor"
          ];
          auto_update = "all";
          source = [
            {
              name = "official";
              kind = "git";
              location = "https://github.com/noctalia-dev/official-plugins";
            }
            {
              name = "community";
              kind = "git";
              location = "https://github.com/noctalia-dev/community-plugins";
            }
          ];
        };

        shell = {
          polkit_agent = true;
          umbriel_audio_provider_enabled = true;
          greeter_sync.auto_sync = true;
          telemetry_enabled = false;
          screen_time_enabled = true;
          settings_show_advanced = false;
          password_style = "random";
          clipboard_history_max_entries = 200;
          clipboard_auto_paste = "ctrl_v";
          avatar_path = "${homeDir}/.face";
          launch_apps_as_systemd_services = true;
          font_family = "Inter";

          panel = {
            transparency_mode = "soft";
            control_center_placement = "floating";
            session_placement = "floating";
            wallpaper_placement = "floating";
            open_near_click_launcher = true;
            open_near_click_clipboard = true;
            open_near_click_control_center = true;
          };

          launcher = {
            app_grid = true;
            auto_paste = "ctrl_v";
            compact = true;
            show_app_actions = true;
          };

          screenshot = {
            directory = "${homeDir}/Pictures/Screenshots";
            freeze_screen = true;
            save_to_file = false;
            copy_to_clipboard = true;
            annotate = true;
            filename_pattern = "Screenshot_%Y-%m-%d_%H-%M-%S";
          };

          session = {
            grid = true;
            grid_columns = 3;
            actions = lib.imap1 (i: entry: {shortcut = toString i;} // entry) [
              {
                action = "lock";
                enabled = true;
              }
              {
                action = "logout";
                enabled = true;
              }
              {
                action = "suspend";
                enabled = true;
                lockscreen_shortcut = "Escape";
              }
              {
                action = "command";
                label = "Hibernate";
                glyph = "hibernate";
                command = "systemctl hibernate";
                variant = "default";
              }
              {
                action = "reboot";
                enabled = true;
                countdown_seconds = 3;
              }
              {
                action = "shutdown";
                enabled = true;
                variant = "destructive";
                countdown_seconds = 5;
              }
            ];
          };
        };

        battery.warning_threshold = 15;

        notification = {
          history_retention_hours = 5;
          follow_focused_output = true;
          max_visible = 4;
          newest_on_edge = true;
        };

        osd.follow_focused_output = true;

        theme = {
          mode = "dark";
          source = "wallpaper";
          pure_black_dark = true;
          builtin = "Catppuccin";
          community_palette = "Oxocarbon";
          wallpaper_scheme = "m3-content";
          templates = {
            enable_builtin_templates = true;
            builtin_ids = ["kitty" "gtk3" "gtk4" "umbriel"];
            enable_community_templates = true;
            community_ids = ["fastfetch" "bat" "micro"];
          };
        };

        wallpaper = {
          enabled = true;
          transition_on_startup = true;
          directory = wallpapersDir;
          default.path = defaultWallpaper;
          last.path = defaultWallpaper;
          automation = {
            enabled = true;
            interval_seconds = 1800;
            order = "random";
            recursive = false;
            pause_on_fullscreen = true;
          };
        };

        # Only used by compositors like niri; Umbriel renders its own overview backdrop
        backdrop.enabled = false;

        lockscreen = {
          enabled = true;
          blurred_desktop = true;
          dnd = true;
          grace_period_seconds = 3;
          blur_intensity = 0.5;
          tint_intensity = 0.3;
        };

        lockscreen_widgets.enabled = true;
        desktop_widgets.enabled = false;

        # Umbriel owns top-left hot corner (overview-open)
        hot_corners.enabled = false;

        weather.enabled = true;
        system.monitor.enabled = true;

        nightlight = {
          enabled = true;
          force = true;
          temperature_day = 5100;
          temperature_night = 3850;
        };

        idle = {
          pre_action_fade_seconds = 8;
          behavior =
            lib.mapAttrs (action: timeout: {
              inherit action timeout;
              enabled = true;
            }) {
              lock = 300;
              screen_off = 360;
              suspend = 900;
            };
        };

        audio = {
          enable_sounds = true;
          enable_power_sounds = true;
          enable_notification_sounds = true;
          enable_screenshot_sounds = true;
          enable_volume_sounds = true;
          enable_overdrive = true;
          sound_theme = "freedesktop";
          sound_volume = 1.0;
        };

        location.auto_locate = true;

        control_center.shortcuts = map (type: {inherit type;}) [
          "wifi"
          "bluetooth"
          "caffeine"
          "notification"
          "nightlight"
          "power_profile"
        ];

        bar.default = {
          capsule = true;
          thickness = 26;
          margin_ends = 48;
          background_opacity = 0.6;
          start = ["workspaces" "privacy" "group:g5" "nix-monitor"];
          center = ["media" "clock"];
          end = [
            "lock_keys"
            "tray"
            "notifications"
            "clipboard"
            "screen_recorder"
            "group:g4"
            "group:g1"
            "group:g6"
            "group:g2"
            "group:g3"
          ];
          capsule_group = [
            (mkStaticGroup "g1" ["bluetooth" "udiskie"])
            (mkAccordionGroup "g2" ["volume" "brightness"])
            (mkAccordionGroup "g3" ["session" "control-center"])
            (mkAccordionGroup "g4" ["network" "network_tx" "network_rx"])
            (mkStaticGroup "g5" ["cpu" "ram" "temp"])
            (mkAccordionGroup "g6" ["battery" "power_profile"])
          ];
        };

        widget =
          {
            clock = {
              type = "clock";
              format = "{:%H:%M %a, %b %d}";
            };
            media = {
              type = "media";
              hide_when_no_media = true;
              hide_when_idle = true;
              circular_album_art = true;
              art_size = 16;
              title_scroll = "while_playing";
            };
            tray = {
              type = "tray";
              drawer = true;
              drawer_columns = 3;
            };
            bluetooth = mkPeekWidget "bluetooth" {hide_when_no_connected_device = true;};
            battery = mkStaticWidget "battery" {
              display_mode = "glyph";
              show_label = true;
              label_content = "percent";
            };
            privacy = {
              type = "privacy";
              hide_inactive = true;
            };
            screen_recorder.type = "noctalia/screen_recorder:recorder";
            udiskie = {
              type = "aristides/udiskie:status";
              hide_when_empty = true;
              show_count = true;
            };
            lock_keys = {
              display = "full";
              hide_when_off = true;
            };
            nix-monitor = {
              type = "avivbintangaringga/nix-monitor:nix-monitor";
              show_text = false;
            };
          }
          // lib.genAttrs ["volume" "brightness" "network"] (type: mkStaticWidget type {})
          // lib.genAttrs ["network_tx" "network_rx" "cpu" "ram" "temp"] (_: {
            visualization = "none";
          });

        plugin_settings = {
          "noctalia/screen_recorder" = {
            filename_pattern = "recording_%Y%m%d_%H%M%S";
            copy_to_clipboard = true;
            directory = "${homeDir}/Videos/Screencasts";
          };

          "aristides/udiskie" = {
            enable_notifications = true;
            auto_open_filemanager = false;
            file_manager_cmd = "thunar";
          };

          "yuuto/calculator" = {
            precision = 8;
            angle_unit = "deg";
            panel_layer = "overlay";
          };
        };
      };
    };

    home.file = {
      "Pictures/Wallpapers/default.jpg".source = ../../../assets/wallpaper.jpg;
      "Pictures/Screenshots/.keep".text = "";
      "Videos/Screencasts/.keep".text = "";
    };
  };
}
