# V15

Daily-driver desktop, codenamed "Frieren" (see [../README.md](../README.md#naming-conventions)).
NixOS + preservation, `tmpfs` root wiped every reboot, LUKS + LVM + Btrfs on NVMe, Umbriel + Noctalia,
home-manager.

Disk layout is declarative via [disko](./_disko.nix), device `/dev/nvme0n1`.

Related:

- [_disko.nix](./_disko.nix)
- [_hardware.nix](./_hardware.nix)

Deploy: `sudo nixos-rebuild switch --flake .#V15`, or `just switch` (pass `-H V15` on the first switch before rebooting/applying the new `V15` hostname). See the repo root
[README](../../README.md) for a from-scratch install.
