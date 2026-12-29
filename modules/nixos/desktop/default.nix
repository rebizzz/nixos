{inputs, ...}: {
  flake.modules.nixos.desktop = {
    pkgs,
    config,
    ...
  }: {
    imports = [inputs.umbriel.nixosModules.default];

    services.flatpak.enable = true;

    xdg.portal = {
      enable = true;
      xdgOpenUsePortal = true;
      config.common.default = ["gtk"];
    };

    environment = {
      sessionVariables = {
        NIXOS_OZONE_WL = "1";
        ELECTRON_OZONE_PLATFORM_HINT = "auto";
        QT_QPA_PLATFORM = "wayland;xcb";
        _JAVA_AWT_WM_NONREPARENTING = "1";
      };

      systemPackages = [
        pkgs.ffmpegthumbnailer
        pkgs.file-roller

        pkgs.loupe
        pkgs.papers
        pkgs.xdg-utils
        pkgs.dex
        pkgs.wl-clipboard
      ];
    };

    programs = {
      umbriel.enable = true;

      nh = {
        enable = true;
        flake = "${config.myConfig.user.home}/opt/nixos";
      };

      thunar = {
        enable = true;
        plugins = with pkgs; [
          thunar-archive-plugin
          thunar-volman
          thunar-media-tags-plugin
          thunar-shares-plugin
        ];
      };
    };

    # Allow Umbriel to request SCHED_RR priority 1 so the cursor stays smooth under heavy CPU load.
    systemd.services."user@".serviceConfig.LimitRTPRIO = 1;
  };
}
