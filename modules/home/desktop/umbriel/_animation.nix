_: {
  programs.umbriel.settings.animation = {
    enabled = true;
    duration_ms = 220;
    curve = "easeout";

    windows_in = {
      enabled = true;
      style = "popin";
      scale = 0.88;
      curve = "spring:0.75,700";
    };

    windows_out = {
      enabled = true;
      style = "popin";
      scale = 0.90;
      curve = "spring:1,1200";
    };

    windows_minimize = {
      enabled = true;
      scale = 0.5;
      curve = "spring:1,1000";
    };

    windows_move = {
      enabled = true;
      curve = "spring:0.75,650";
    };

    windows_resize = {
      enabled = true;
      curve = "spring:1,850";
    };

    windows_opacity = {
      enabled = true;
      curve = "spring:1,900";
    };

    border = {
      enabled = true;
      curve = "spring:1,900";
    };

    workspaces = {
      enabled = true;
      style = "slide";
      curve = "spring:1,800";
    };

    overview = {
      enabled = true;
      curve = "spring:1,750";
      workspace_curve = "spring:1,900";
    };

    scratchpad = {
      enabled = true;
      curve = "spring:1,800";
      dim = 0.55;
      blur = true;
      blur_strength = 0.85;
    };

    dialogs = {
      enabled = true;
      dim = 0.35;
    };

    dim_unfocused = {
      enabled = true;
      dim = 0.15;
    };

    windows_drag = {
      physics = true;
      stiffness = 36.0;
      damping = 6.0;
      coupling = 90.0;
      pointer_response = 2.0;
      max_displacement_px = 200.0;
      settle_after_pause_s = 0.25;
    };
  };
}
