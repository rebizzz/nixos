_: {
  flake.modules.nixos.gaming = {
    config,
    pkgs,
    ...
  }: {
    programs.gamemode = {
      enable = true;
      enableRenice = true;
      settings.general = {
        softrealtime = "auto";
        renice = 10;
      };
    };

    users.users.${config.myConfig.user.name}.extraGroups = ["gamemode"];

    services.udev.packages = [pkgs.game-devices-udev-rules];

    environment.systemPackages = with pkgs; [
      lutris
      protonplus
    ];
  };
}
