_: {
  programs.umbriel.settings.output = {
    "eDP-1" = {
      vrr = "disabled";
      direct_scanout = false;
      workspaces = "dynamic";
    };
    "DP-1" = {
      vrr = "fullscreen";
      workspaces = "dynamic";
    };
    "DP-2" = {
      vrr = "fullscreen";
      workspaces = "dynamic";
    };
    "HDMI-A-1" = {
      vrr = "fullscreen";
      workspaces = "dynamic";
    };
  };
}
