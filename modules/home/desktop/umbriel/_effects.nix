{
  inputs,
  pkgs,
  ...
}: let
  effectsDir = "${inputs.umbriel.packages.${pkgs.stdenv.hostPlatform.system}.default}/share/umbriel/effects";
in {
  programs.umbriel.settings = {
    include.files = [
      "${effectsDir}/screen/vignette/effect.toml"
    ];

    effects = {
      screen_cast = "vignette";
      max_fps = 60;
    };
  };
}
