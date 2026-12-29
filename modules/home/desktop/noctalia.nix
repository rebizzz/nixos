_: {
  flake.modules.homeManager.noctalia = {
    config,
    lib,
    ...
  }: let
    homeDir = config.home.homeDirectory;
    screenshotsDir = "${homeDir}/Pictures/Screenshots";
    wallpapersDir = "${homeDir}/Pictures/Wallpapers";
    screencastsDir = "${homeDir}/Videos/Screencasts";
    wallpaperAsset = ../../../assets/wallpaper.jpg;
    mkCapsuleGroup = id: accordion: accordion_direction: members: {
      inherit id accordion accordion_direction members;
      enabled = true;
      border_width = 1.0;
      fill = "surface_container";
      opacity = 1.0;
      padding = 6.0;
    };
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
            directory = screenshotsDir;
            freeze_screen = true;
            save_to_file = false;
            copy_to_clipboard = true;
            annotate = true;
            filename_pattern = "Screenshot_%Y-%m-%d_%H-%M-%S";
          };
        };

        battery = {
          warning_threshold = 15;
        };

        notification = {
          history_retention_hours = 5;
          follow_focused_output = true;
          max_visible = 4;
          newest_on_edge = true;
        };

        osd = {
          follow_focused_output = true;
        };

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
          default.path = "${wallpapersDir}/nature/night_arctic.jpg";
          last.path = "${wallpapersDir}/nature/night_arctic.jpg";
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

        lockscreen_widgets = {
          enabled = true;
        };

        desktop_widgets.enabled = false;

        # Umbriel owns top-left hot corner (overview-open)
        hot_corners.enabled = false;

        weather = {
          enabled = true;
        };

        system.monitor = {
          enabled = true;
        };

        nightlight = {
          enabled = true;
          force = true;
          temperature_day = 5100;
          temperature_night = 5000;
        };

        idle = {
          pre_action_fade_seconds = 8;
          behavior = {
            lock = {
              action = "lock";
              enabled = true;
              timeout = 300;
            };
            screen_off = {
              action = "screen_off";
              enabled = true;
              timeout = 360;
            };
            suspend = {
              action = "suspend";
              enabled = true;
              timeout = 900;
            };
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

        shell.session = {
          grid = true;
          grid_columns = 3;
          actions = [
            {
              action = "lock";
              enabled = true;
              shortcut = "1";
            }
            {
              action = "logout";
              enabled = true;
              shortcut = "2";
            }
            {
              action = "suspend";
              enabled = true;
              shortcut = "3";
              lockscreen_shortcut = "Escape";
            }
            {
              action = "command";
              label = "Hibernate";
              glyph = "hibernate";
              command = "systemctl hibernate";
              variant = "default";
              shortcut = "4";
            }
            {
              action = "reboot";
              enabled = true;
              countdown_seconds = 3;
              shortcut = "5";
            }
            {
              action = "shutdown";
              enabled = true;
              variant = "destructive";
              countdown_seconds = 5;
              shortcut = "6";
            }
          ];
        };

        control_center.shortcuts = [
          {type = "wifi";}
          {type = "bluetooth";}
          {type = "caffeine";}
          {type = "notification";}
          {type = "nightlight";}
          {type = "power_profile";}
        ];

        bar.default = {
          capsule = true;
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
            (mkCapsuleGroup "g1" false "end" ["bluetooth" "udiskie"])
            (mkCapsuleGroup "g2" true "start" ["volume" "brightness"])
            (mkCapsuleGroup "g3" true "start" ["session" "control-center"])
            (mkCapsuleGroup "g4" true "start" ["network" "network_tx" "network_rx"])
            (mkCapsuleGroup "g5" false "end" ["cpu" "ram" "temp"])
            (mkCapsuleGroup "g6" true "start" ["battery" "power_profile"])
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
              art_size = 20;
              title_scroll = "while_playing";
            };
            bluetooth = mkPeekWidget "bluetooth" {hide_when_no_connected_device = true;};
            volume = mkPeekWidget "volume" {};
            brightness = mkPeekWidget "brightness" {};
            battery = mkPeekWidget "battery" {};
            network = mkPeekWidget "network" {};
            privacy = {
              type = "privacy";
              hide_inactive = true;
            };
            screen_recorder = {
              type = "noctalia/screen_recorder:recorder";
            };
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
          // lib.genAttrs ["network_tx" "network_rx" "cpu" "ram" "temp"] (_: {
            visualization = "none";
          });

        plugin_settings = {
          "noctalia/screen_recorder" = {
            filename_pattern = "recording_%Y%m%d_%H%M%S";
            copy_to_clipboard = true;
            directory = screencastsDir;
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
      "Pictures/Wallpapers/default.jpg".source = wallpaperAsset;
      "Pictures/Screenshots/.keep".text = "";
      "Videos/Screencasts/.keep".text = "";
    };
  };
}
