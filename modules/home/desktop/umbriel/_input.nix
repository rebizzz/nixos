_: {
  programs.umbriel.settings.input = {
    middle_click_paste = false;
    tiled_edge_resize = true;
    mod_right_double_click = "maximize";

    keyboard = {
      layout = "us";
      repeat_delay = 250;
      repeat_rate = 35;
      numlock_toggle = false;
    };

    touchpad = {
      tap = true;
      tap_and_drag = true;
      natural_scroll = true;
      disable_while_typing = true;
      click_method = "clickfinger";
      scroll_factor = 0.6;
      gestures = {
        three_finger = {
          up = "workspaces";
          down = "workspaces";
          left = "workspaces";
          right = "workspaces";
        };
        four_finger = {
          up = "overview";
          down = "overview_spread";
          left = "none";
          right = "none";
        };
      };
    };

    mouse = {
      accel_profile = "adaptive";
      natural_scroll = false;
    };

    cursor = {
      theme = "Bibata-Modern-Classic";
      size = 24;
      hide_when_typing = true;
      hide_timeout_ms = 30000;
    };

    focus = {
      follows_mouse = "sloppy";
      follows_mouse_max_scroll = 0.5;
      hover_raises = true;
      hover_raise_delay_ms = 250;
    };
  };
}
