_: {
  flake.modules.homeManager.easyeffects = {
    config,
    lib,
    pkgs,
    ...
  }: let
    presetsDir = ../../hosts/laptop/presets;
    dataDir = "${config.xdg.dataHome}/easyeffects";
  in {
    services.easyeffects = {
      enable = true;

      settings = {
        Style = {
          forceBreezeTheme = true;
        };
        Window = {
          enableServiceMode = true;
          noWindowAfterStarting = true;
          showTrayIcon = true;
          processAllOutputs = false;
          outputAutoloadingUsesFallback = true;
          outputAutoloadingFallbackPreset = "Nothing";
          inputAutoloadingUsesFallback = true;
          inputAutoloadingFallbackPreset = "Nothing";
          resetBypassOnDeviceChange = true;
        };
        StreamOutputs = {
          useDefaultOutputDevice = true;
        };
        StreamInputs = {
          useDefaultInputDevice = true;
        };
      };
    };

    home.activation.easyeffectsPresets = lib.hm.dag.entryAfter ["writeBoundary"] ''
      eeData="${dataDir}"
      run ${pkgs.coreutils}/bin/mkdir -p "$eeData/output" "$eeData/input" "$eeData/irs" "$eeData/autoload/output" "$eeData/autoload/input"

      seed_dir() {
        local src="$1"
        local dst="$2"
        for f in "$src"/*; do
          [ -f "$f" ] || continue
          local target="$dst/$(${pkgs.coreutils}/bin/basename "$f")"
          if [ ! -e "$target" ]; then
            run ${pkgs.coreutils}/bin/install -Dm0644 "$f" "$target"
          fi
        done
      }

      seed_dir "${presetsDir}/output" "$eeData/output"
      seed_dir "${presetsDir}/input" "$eeData/input"
      seed_dir "${presetsDir}/irs" "$eeData/irs"
      seed_dir "${presetsDir}/autoload/output" "$eeData/autoload/output"
      seed_dir "${presetsDir}/autoload/input" "$eeData/autoload/input"
    '';
  };
}
