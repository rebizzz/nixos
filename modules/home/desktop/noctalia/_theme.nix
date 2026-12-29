{config, ...}: let
  homeDir = config.home.homeDirectory;
  wallpapersDir = "${homeDir}/Pictures/Wallpapers";
  defaultWallpaper = "${wallpapersDir}/nature/night_arctic.jpg";
in {
  programs.noctalia.settings = {
    theme = {
      mode = "dark";
      source = "wallpaper";
      pure_black_dark = true;
      builtin = "Catppuccin";
      community_palette = "Oxocarbon";
      wallpaper_scheme = "m3-content";
      templates = {
        enable_builtin_templates = true;
        builtin_ids = ["kitty" "gtk3" "gtk4" "umbriel"];
        enable_community_templates = true;
        community_ids = ["fastfetch" "bat" "micro"];
      };
    };

    wallpaper = {
      enabled = true;
      transition_on_startup = true;
      directory = wallpapersDir;
      default.path = defaultWallpaper;
      last.path = defaultWallpaper;
      automation = {
        enabled = true;
        interval_seconds = 1800;
        order = "random";
        recursive = false;
        pause_on_fullscreen = true;
      };
    };
  };

  home.file."Pictures/Wallpapers/default.jpg".source = ../../../../assets/wallpaper.jpg;
}
