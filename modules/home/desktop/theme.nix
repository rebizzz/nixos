_: {
  flake.modules.homeManager.theme = {pkgs, ...}: {
    home.pointerCursor = {
      enable = true;
      name = "Bibata-Modern-Classic";
      package = pkgs.bibata-cursors;
      size = 24;
      gtk.enable = true;
    };

    gtk = {
      enable = true;
      theme = {
        name = "Adwaita-dark";
        package = pkgs.gnome-themes-extra;
      };
      iconTheme = {
        name = "MoreWaita";
        package = pkgs.morewaita-icon-theme;
      };
      font = {
        name = "Inter";
        size = 11;
      };
      gtk3.extraConfig.gtk-application-prefer-dark-theme = true;
      gtk4.extraConfig.gtk-application-prefer-dark-theme = true;
    };

    dconf.settings."org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
      gtk-theme = "Adwaita-dark";
      font-name = "Inter 11";
      document-font-name = "Inter 11";
      monospace-font-name = "JetBrainsMono Nerd Font Mono 11";
    };

    qt = {
      enable = true;
      platformTheme = {
        name = "kde";
        package = [
          pkgs.kdePackages.kio
          pkgs.kdePackages.plasma-integration
        ];
      };
      style.name = "breeze";
      kde.settings.kdeglobals = {
        General = {
          ColorScheme = "BreezeDark";
          Name = "BreezeDark";
          widgetStyle = "Breeze";
        };
        Icons.Theme = "MoreWaita";
      };
    };
  };
}
