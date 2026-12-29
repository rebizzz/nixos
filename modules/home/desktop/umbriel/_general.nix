_: {
  programs.umbriel.settings = {
    general = {
      autostart = ["dex --autostart --environment umbriel"];
      mod_key = "Super";
      show_cheatsheet = false;
      focus_on_activate = true;
      attach_modal_dialogs = true;
      honor_restored_maximize = true;
      xwayland = true;
      xwayland_native_resolution = true;
      xwayland_xsettings = true;
    };

    workspaces = {
      back_and_forth = true;
      skip_empty = true;
      cross_output_switch = "focus";
    };

    scratchpad = [
      {
        name = "special";
        proportional_size = true;
      }
      {
        name = "communication";
        spawn_when_empty = "discord";
        hide_when_empty = true;
        proportional_size = true;
      }
      {
        name = "music";
        hide_when_empty = true;
        proportional_size = true;
      }
      {
        name = "sysmon";
        spawn_when_empty = "kitty --class btop -e btop";
        hide_when_empty = true;
        proportional_size = true;
      }
      {
        name = "todo";
        proportional_size = true;
      }
    ];

    overview = {
      zoom = 0.52;
      background_blur = true;
      workspace_wallpaper = true;
      shortcuts = true;
      titles = true;
      close_buttons = true;
      right_button_pan = true;
      shortcut_keys = "1234567890";

      spread = {
        all_workspaces = true;
        all_outputs = true;
        workspace_strip = true;
        strip_size = 1.0;
        show_app_icon = true;
      };

      switcher = {
        style = "carousel";
        mru = true;
        show_caption = true;
        show_count = true;
        show_app_icon = true;
        colorize_icons = false;
        show_all_outputs = true;
        current_workspace_only = false;
      };
    };

    environment = {
      QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
      SDL_VIDEODRIVER = "wayland";
    };

    events = {
      lid_close = "umbriel msg output-disable eDP-1";
      lid_open = "umbriel msg output-enable eDP-1";
    };

    hot_corners.top_left = {
      enabled = true;
      delay_ms = 350;
      action = "overview-open";
    };

    include.optional.files = ["noctalia.toml"];
  };
}
