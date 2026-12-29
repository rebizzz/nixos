_: {
  flake.modules.homeManager.noctalia = _: {
    imports = [
      ./_shell.nix
      ./_bar.nix
      ./_theme.nix
      ./_system.nix
      ./_plugins.nix
    ];

    programs.noctalia = {
      enable = true;
      systemd.enable = true;
    };

    home.file = {
      "Pictures/Screenshots/.keep".text = "";
      "Videos/Screencasts/.keep".text = "";
    };
  };
}
