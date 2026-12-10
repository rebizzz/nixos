{inputs, ...}: {
  flake.modules.nixos.nix = _: {
    nixpkgs.config.allowUnfree = true;
    environment.sessionVariables.NIXPKGS_ALLOW_UNFREE = "1";
    programs.command-not-found.enable = false;

    documentation = {
      enable = false;
      nixos.enable = false;
      man.enable = false;
      info.enable = false;
      doc.enable = false;
    };
    environment.defaultPackages = [];

    nix = {
      channel.enable = false;
      registry.nixpkgs.flake = inputs.nixpkgs;

      settings = {
        nix-path = ["nixpkgs=${inputs.nixpkgs}"];
        experimental-features = ["nix-command" "flakes"];
        warn-dirty = true;

        max-jobs = 2;
        cores = 2;

        keep-outputs = true;
        keep-derivations = true;

        auto-optimise-store = true;
        http-connections = 50;

        builders-use-substitutes = true;
        download-buffer-size = 268435456;
        connect-timeout = 5;

        substituters = [
          "https://cache.nixos.org"
          "https://nix-community.cachix.org"
          "https://noctalia.cachix.org"
          "https://umbriel.cachix.org"
        ];

        trusted-users = ["root" "@wheel"];

        trusted-public-keys = [
          "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
          "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
          "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
          "umbriel.cachix.org-1:JfNq/2yg2S6D6z4Z2dVSZrZlDPQTKtexB6GAVLD98nw="
        ];

        fallback = true;

        min-free = 16106127360;
        max-free = 26843545600;
      };

      gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 30d";
      };

      daemonCPUSchedPolicy = "batch";
      daemonIOSchedClass = "best-effort";
      daemonIOSchedPriority = 7;
    };
  };
}
