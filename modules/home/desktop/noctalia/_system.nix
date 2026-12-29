{lib, ...}: {
  programs.noctalia.settings = {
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

    battery.warning_threshold = 15;
    weather.enabled = true;
    system.monitor.enabled = true;
    location.auto_locate = true;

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
  };
}
