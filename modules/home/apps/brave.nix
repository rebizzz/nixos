let
  bitwarden = "nngceckbapebfimnlniiiahkandclblb";
  darkReader = "eimadpbcbfnmbkopoojfekhnkhdbieeh";
  sponsorBlock = "mnjggcdmjocbbbhaepdhchncahnbgone";
  blackHoleTheme = "faeadnfmdfamenfhaipofoffijhlnkif";
in {
  flake.modules.homeManager.brave = {pkgs, ...}: {
    programs.brave = {
      enable = true;
      package = pkgs.brave-origin;
      extensions = [
        {id = bitwarden;}
        {id = darkReader;}
        {id = sponsorBlock;}
        {id = blackHoleTheme;}
      ];
      commandLineArgs = [
        "--ozone-platform-hint=auto"
        "--enable-wayland-ime"
        "--wayland-text-input-version=3"
        "--ignore-gpu-blocklist"
        "--enable-gpu-rasterization"
        "--disable-quic"
        "--process-per-site"
        "--disk-cache-size=1073741824"
        "--enable-features=AcceleratedVideoDecodeLinuxZeroCopyGL,AcceleratedVideoDecodeLinuxGL,AcceleratedVideoEncoder,ParallelDownloading,SpeculativeServiceWorkerWarmUp,CanvasOopRasterization,WaylandWindowDecorations"
        "--disable-features=OutdatedBuildDetector,UseChromeOSDirectVideoDecoder"
      ];
    };
  };
}
