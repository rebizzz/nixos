{
  lib,
  config,
  ...
}: let
  common = import ./_common.nix {inherit lib;};
  diskCfg = config.host.disk;
in {
  options.host.disk = {
    device = common.strOption "/dev/sda";
    espSize = common.strOption "1024M";
  };

  config.disko.devices.disk.main = {
    inherit (diskCfg) device;
    type = "disk";
    content = {
      type = "gpt";
      partitions = {
        ESP = common.mkEspPartition diskCfg.espSize;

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
