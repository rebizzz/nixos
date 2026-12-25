{
  mkSubvolumes = let
    opts = ["compress=zstd:3" "noatime" "space_cache=v2" "discard=async"];
    subvol = mountpoint: {
      inherit mountpoint;
      mountOptions = opts;
    };
  in {
    "/@home" = subvol "/home";
    "/@nix" = subvol "/nix";
    "/@persistent" = subvol "/persistent";
    "/@tmp" = subvol "/tmp";
  };

  mkTmpfsRoot = size: {
    fsType = "tmpfs";
    mountOptions = [
      "size=${size}"
      "mode=755"
      "x-gvfs-notrash"
    ];
  };

  mkEspPartition = espSize: {
    priority = 1;
    name = "ESP";
    start = "1M";
    end = espSize;
    type = "EF00";
    content = {
      type = "filesystem";
      format = "vfat";
      mountpoint = "/boot";
      mountOptions = ["fmask=0077" "dmask=0077"];
    };
  };
}
