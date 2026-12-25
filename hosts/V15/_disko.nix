{
  imports = [../../lib/disko/tmpfs-luks-btrfs.nix];

  host.disk.device = "/dev/nvme0n1";
}
