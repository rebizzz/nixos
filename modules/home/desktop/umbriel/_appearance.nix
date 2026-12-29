_: {
  programs.umbriel.settings = {
    appearance = {
      prefer_no_csd = true;
      border_width = 1;
      corner_radius = 14;
      corner_shape = "smooth";
      drag_opacity = 0.85;

      shadow = {
        enabled = true;
        softness = 12;
        offset_x = 0;
        offset_y = 4;
      };

      blur = {
        enabled = true;
        client_requests = false;
        optimized = true;
        passes = 1;
        radius = 4;
        noise = 0.015;
        brightness = 0.85;
        contrast = 0.92;
        saturation = 1.15;
      };
    };

    colors.shadow = "#00000055";
  };
}
