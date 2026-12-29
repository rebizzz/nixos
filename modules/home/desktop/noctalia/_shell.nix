{
  config,
  lib,
  ...
}: let
  homeDir = config.home.homeDirectory;
in {
  programs.noctalia.settings = {
    shell = {
      polkit_agent = true;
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

    notification = {
      history_retention_hours = 5;
      follow_focused_output = true;
      max_visible = 4;
      newest_on_edge = true;
    };

    osd.follow_focused_output = true;

    control_center.shortcuts = map (type: {inherit type;}) [
      "wifi"
      "bluetooth"
      "caffeine"
      "notification"
      "nightlight"
      "power_profile"
    ];
  };
}
