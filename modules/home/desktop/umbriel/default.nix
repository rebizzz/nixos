{inputs, ...}: {
  flake.modules.homeManager.umbriel = _: {
    imports = [
      inputs.umbriel.homeModules.default
      ./_general.nix
      ./_appearance.nix
      ./_animation.nix
      ./_effects.nix
      ./_input.nix
      ./_layout.nix
      ./_output.nix
      ./_rules.nix
      ./_binds.nix
    ];

    programs.umbriel = {
      enable = true;
      package = null;
    };
  };
}
