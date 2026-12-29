_: {
  programs.umbriel.settings.output = {
    "eDP-1" = {
      scale = 1.25;
      focus_at_startup = true;
      vrr = "disabled";
      direct_scanout = true;
      workspaces = "dynamic";
    };
    "DP-1" = {
      vrr = "fullscreen_any";
      tearing = true;
      hdr = "auto";
      bit_depth = 10;
      color_profile = "edid";
      sdr_gamut = "srgb";
      workspaces = "dynamic";
    };
    "DP-2" = {
      vrr = "fullscreen_any";
      tearing = true;
      hdr = "auto";
      bit_depth = 10;
      color_profile = "edid";
      sdr_gamut = "srgb";
      workspaces = "dynamic";
    };
    "HDMI-A-1" = {
      vrr = "fullscreen_any";
      tearing = true;
      hdr = "auto";
      bit_depth = 10;
      color_profile = "edid";
      sdr_gamut = "srgb";
      workspaces = "dynamic";
    };
  };
}
