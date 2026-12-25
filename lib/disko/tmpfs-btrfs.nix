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
                type = "btrfs";
                subvolumes = common.mkSubvolumes;
              };
            };
          };
        };
      };
    };
  };
}
