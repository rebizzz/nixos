{inputs, ...}: {
  flake.modules.homeManager.default = {
    pkgs,
    config,
    ...
  }: let
    homeDir = config.home.homeDirectory;
  in {
    imports = with inputs.self.modules.homeManager; [
      inputs.nix-index-database.homeModules.nix-index
      umbriel
      noctalia
      kitty
      fish
      git
      micro
      brave
      discord
      theme
      mime
      prismlauncher
      aria2
      easyeffects
    ];

    home = {
      stateVersion = "27.05";
      packages = [
        pkgs.gpu-screen-recorder
        pkgs.udiskie
        pkgs.pwvucontrol
      ];
      file = {
        ".face".source = ../../assets/avatar.jpeg;
        ".face.icon".source = ../../assets/avatar.jpeg;
      };
      sessionVariables = {
        BROWSER = "brave-origin";
      };
    };

    gtk.gtk3.bookmarks = [
      "file://${homeDir}/Documents Documents"
      "file://${homeDir}/Downloads Downloads"
      "file://${homeDir}/Music Music"
      "file://${homeDir}/Pictures Pictures"
      "file://${homeDir}/Videos Videos"
    ];

    manual = {
      html.enable = false;
      json.enable = false;
      manpages.enable = false;
    };

    programs = {
      nix-index = {
        enable = true;
        enableFishIntegration = true;
      };
      nix-index-database.comma.enable = true;
    };
  };
}
