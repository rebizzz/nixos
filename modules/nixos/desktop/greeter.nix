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
        session.default = "Umbriel";
        user.default = config.myConfig.user.name;
        keyboard.layout = "us";
        cursor.size = 24;
        pointer.accel_profile = "adaptive";
        idle.timeout = 180;
        appearance = {
          password_style = "random";
          hide_logo = true;
          scheme_selector_position = "hidden";
        };
      };
    };
  };
}
