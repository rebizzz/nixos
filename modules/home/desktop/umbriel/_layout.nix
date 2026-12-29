_: {
  programs.umbriel.settings.layout = {
    # Switch between "scrolling", "dwindle", "master", or "stacking"
    mode = "scrolling";
    gap = 7;
    extent_presets = [0.333 0.5 0.667 1.0];
    client_maximize = "column";
    new_exits_fullscreen = ["tiled" "floating"];

    scrolling = {
      default_extent_fraction = 0.5;
      center_underfull_strip = false;
      center_focused = "never";
      center_on_overview_select = true;
      scroll_step = 60;
    };

    dwindle = {
      preserve_split = true;
      new_toward_cursor = true;
    };

    master = {
      position = "left"; # "left", "right", or "center"
      default_width_fraction = 0.55; # 0.1-0.9
      new_on_top = true;
      new_becomes_master = false;
    };

    tabs = {
      default_display = "normal";
      new_tab_position = "after_active";
      wrap_focus = true;
      scroll_switches_tabs = true;
      middle_click_closes = true;
    };
  };
}
