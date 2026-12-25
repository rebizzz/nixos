{
  lib,
  config,
  ...
}: let
  common = import ./_common.nix;
  diskCfg = config.host.disk;
  strOption = default:
    lib.mkOption {
      type = lib.types.str;
      inherit default;
    };
in {
  options.host.disk = {
    device = strOption "/dev/nvme0n1";
    espSize = strOption "1022M";
    rootTmpfsSize = strOption "25%";
  };

  config.disko.devices = {
    nodev."/" = common.mkTmpfsRoot diskCfg.rootTmpfsSize;

    disk.main = {
      inherit (diskCfg) device;
      type = "disk";
      content = {
        type = "gpt";
        partitions = {
          ESP = common.mkEspPartition diskCfg.espSize;

          root = {
            size = "100%";
            content = {
              type = "btrfs";
              subvolumes = common.mkSubvolumes;
            };
          };
        };
      };
    };
  };
}
