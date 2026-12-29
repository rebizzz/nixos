{config, ...}: let
  homeDir = config.home.homeDirectory;
in {
  programs.noctalia.settings = {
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

    plugin_settings = {
      "noctalia/screen_recorder" = {
        filename_pattern = "recording_%Y%m%d_%H%M%S";
        copy_to_clipboard = true;
        directory = "${homeDir}/Videos/Screencasts";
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
}
