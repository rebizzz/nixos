{
  lib,
  config,
  ...
}: let
  common = import ./_common.nix {inherit lib;};
  diskCfg = config.host.disk;
in {
  options.host.disk = {
    device = common.strOption "/dev/nvme0n1";
    luksName = common.strOption "cryptroot";
    luksPasswordFile = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Optional keyfile path used by disko during initial LUKS formatting";
    };
    swapSize = common.strOption "12G";
    espSize = common.strOption "1024M";
    rootTmpfsSize = common.strOption "25%";
  };

  config = {
    fileSystems."/nix".neededForBoot = true;
    fileSystems."/persistent".neededForBoot = true;

    disko.devices = {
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
                settings = {
                  allowDiscards = true;
                  bypassWorkqueues = true;
                };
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
            content = {
              type = "swap";
              discardPolicy = "once";
              resumeDevice = true;
            };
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
  };
}
