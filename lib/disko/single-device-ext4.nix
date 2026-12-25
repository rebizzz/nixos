{
  lib,
  config,
  ...
}: let
  diskCfg = config.host.disk;
in {
  options.host.disk = {
    device = lib.mkOption {
      type = lib.types.str;
      default = "/dev/sda";
    };
    espSize = lib.mkOption {
      type = lib.types.str;
      default = "1024M";
    };
  };

  config.disko.devices.disk.main = {
    inherit (diskCfg) device;
    type = "disk";
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          priority = 1;
          name = "ESP";
          size = diskCfg.espSize;
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
            mountOptions = ["fmask=0077" "dmask=0077"];
          };
        };

        root = {
          size = "100%";
          priority = 2;
          content = {
            type = "filesystem";
            format = "ext4";
            mountpoint = "/";
          };
        };
      };
    };
  };
}
