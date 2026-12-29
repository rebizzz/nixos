{inputs, ...}: {
  flake.modules.nixos.desktop = {
    pkgs,
    config,
    ...
  }: {
    imports = [inputs.umbriel.nixosModules.default];

    services.flatpak.enable = true;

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

    environment.systemPackages = [
      pkgs.ffmpegthumbnailer
      pkgs.file-roller

      pkgs.loupe
      pkgs.papers
      pkgs.xdg-utils
      pkgs.dex
      pkgs.wl-clipboard
    ];

    # Allow Umbriel to request SCHED_RR priority 1 so the cursor stays smooth under heavy CPU load.
    systemd.services."user@".serviceConfig.LimitRTPRIO = 1;
  };
}
