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
    luksName = strOption "cryptroot";
    luksPasswordFile = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Optional keyfile path used by disko during initial LUKS formatting";
    };
    swapSize = strOption "12G";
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
              type = "luks";
              name = diskCfg.luksName;
              settings.allowDiscards = true;
              passwordFile = lib.mkIf (diskCfg.luksPasswordFile != null) diskCfg.luksPasswordFile;
              content = {
                type = "lvm_pv";
                vg = "pool";
              };
            };
          };
        };
      };
    };

    lvm_vg.pool = {
      type = "lvm_vg";
      lvs = {
        swap = {
          size = diskCfg.swapSize;
          content = {type = "swap";};
        };

        root = {
          size = "100%FREE";
          content = {
            type = "btrfs";
            subvolumes = common.mkSubvolumes;
          };
        };
      };
    };
  };
}
