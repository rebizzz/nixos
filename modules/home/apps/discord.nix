_: {
  flake.modules.homeManager.discord = {pkgs, ...}: {
    home.packages = [
      (pkgs.discord.override {
        withOpenASAR = true;
        withEquicord = true;
      })
    ];
  };
}
