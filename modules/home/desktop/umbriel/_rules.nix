_: let
  mkGameRule = match: {
    inherit match;
    vrr = "always";
    tearing = true;
    confine_pointer = true;
    border_effect = "off";
  };
in {
  programs.umbriel.settings = {
    window_rule = [
      {
        default_position = {
          anchor = "center";
          x = 0;
          y = 0;
        };
      }
      {
        match.is_alone = true;
        default_maximize = true;
      }
      # Native blur behind translucent kitty terminals
      {
        match.app_id = "^kitty$";
        blur = true;
        blur_ignore_alpha = 0.01;
      }
      {
        match.title = "^(Open File|Open Folder|(Select|Open)( a)? (File|Folder)s?|Select|Choose a wallpaper|Save As|Library|Choose Where to Download|(Save|Export) Image)";
        default_floating = true;
        default_floating_size = {
          width = 0.6;
          height = 0.7;
        };
      }
      {
        match.title = "^(File (Operation|Upload)( Progress)?|.* Properties|Rename|Copy Files|Move Files|Search Files)";
        default_floating = true;
      }
      {
        match.app_id = "^(lxqt-policykit.*|udiskie|org\\.gnome\\.seahorse\\.Application)$";
        default_floating = true;
      }
      {
        match.app_id = "^(serein|Serein|cz\\.viceverse\\.serein|discord|Discord|vesktop|whatsapp.*)$";
        default_scratchpad = "communication";
        default_floating_size = {
          width = 0.9;
          height = 0.95;
        };
      }
      {
        match.app_id = "^(spotify|Spotify|feishin|Supersonic|Plexamp|Cider|com\\.github\\.th-ch\\.youtube-music|com-maxrave-simpmusic-MainKt)$";
        default_scratchpad = "music";
        default_floating_size = {
          width = 0.9;
          height = 0.95;
        };
      }
      {
        match.app_id = "^btop$";
        default_scratchpad = "sysmon";
        default_floating_size = {
          width = 0.9;
          height = 0.9;
        };
      }
      {
        match.app_id = "^(brave-origin|brave-browser|brave)$";
        default_maximize = true;
        windowed_fullscreen = true;
      }
      {
        match.app_id = ["^org\\.kde\\.haruna$" "^mpv$" "^vlc$"];
        windowed_fullscreen = true;
        border_effect = "off";
        window_effect = "scanlines";
      }
      {
        match.app_id = "^dev\\.noctalia\\.Noctalia$";
        default_floating = true;
        default_floating_size_px = {
          width = 1020;
          height = 900;
        };
        blur_popups = false;
      }
      {
        match.app_id = "^dev\\.noctalia\\.UmbrielSharePicker$";
        default_floating = true;
        default_floating_size_px = {
          width = 800;
          height = 600;
        };
      }
      {
        match.app_id = "^dev\\.noctalia\\.UmbrielShortcuts$";
        default_floating = true;
        default_floating_size_px = {
          width = 940;
          height = 640;
        };
      }
      {
        match.app_id = "^(pavucontrol|org\\.pulseaudio\\.pavucontrol|com\\.saivert\\.pwvucontrol|yad-icon-browser)$";
        default_floating = true;
        default_floating_size = {
          width = 0.6;
          height = 0.7;
        };
      }
      {
        match.app_id = "^(nm-connection-editor|blueman-manager|org\\.gnome\\.Nm-connection-editor|Emulator|zenity|yad|qalculate-gtk|guifetch|wev|org\\.gnome\\.FileRoller|file-roller|feh|imv|org\\.gnome\\.Loupe|swappy|org\\.quickshell)$";
        default_floating = true;
      }
      {
        match.app_id = "^(nwg-look|system-config-printer)$";
        default_floating = true;
        default_floating_size = {
          width = 0.5;
          height = 0.6;
        };
      }
      {
        match.app_id = "^org\\.gnome\\.Settings$";
        default_floating = true;
        default_floating_size = {
          width = 0.7;
          height = 0.8;
        };
      }
      # Browsers expose no semantic PiP role or global position control.
      {
        match.title = "^(Picture-in-Picture|Picture in picture)$";
        default_floating = true;
        default_maximize = false;
        default_pinned = true;
        default_focused = false;
        focus_on_activate = false;
        default_position = {
          anchor = "bottom_right";
          x = 20;
          y = 20;
        };
      }
      {
        match.app_id = "^(xdg-desktop-portal(-.*)?|org\\.freedesktop\\.impl\\.portal\\.desktop\\..*)$";
        default_floating = true;
      }
      {
        match.title = "^Select what to share$";
        default_floating = true;
      }
      # Gaming polish: adaptive sync, tearing, pointer confinement, no distracting border glow
      (mkGameRule {content_type = "game";})
      (mkGameRule {app_id = "^steam_app_.*$";})
      # Privacy: exclude password managers and secret stores from captures
      {
        match.app_id = [
          "^org\\.keepassxc\\.KeePassXC$"
          "^Bitwarden$"
          "^1Password$"
          "^org\\.gnome\\.seahorse\\.Application$"
        ];
        block_capture = true;
      }
      # Clear visual indicator around a window being shared (hidden from viewers)
      {
        match.is_cast_target = true;
        border_width = 3;
        border_color_focused = "#40C057FF";
        border_color_unfocused = "#40C057FF";
      }
    ];

    layer_rule = [
      {
        match.namespace = "^noctalia-(bar-[^\"]+|desktop-widget-[^\"]*)$";
        blur = true;
        blur_ignore_alpha = 0.4;
        blur_popups = true;
      }
      {
        match.namespace = "^noctalia-(notification|dock|panel|attached-panel|osd|window-switcher)$";
        blur = true;
        blur_ignore_alpha = 0.5;
        blur_optimized = false;
        blur_popups = true;
        corner_radius = 14;
      }
      {
        match.namespace = "^noctalia-(panel|attached-panel)$";
        dim_behind = 0.35;
      }
      {
        match.namespace = "^noctalia-notification$";
        block_capture = true;
      }
    ];
  };
}
