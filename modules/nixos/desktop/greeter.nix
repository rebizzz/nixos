_: {
  flake.modules.nixos.greeter = {
    pkgs,
    config,
    ...
  }: {
    services.displayManager.noctalia-greeter = {
      enable = true;
      passwordlessSyncUsers = [config.myConfig.user.name];
      cursorTheme = {
        name = "Bibata-Modern-Classic";
        package = pkgs.bibata-cursors;
      };
      settings = {
        session.default = "umbriel";
        user.default = config.myConfig.user.name;
        keyboard.layout = "us";
        cursor.size = 24;
      };
    };
  };
}
