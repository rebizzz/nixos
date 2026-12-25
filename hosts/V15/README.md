# V15

Daily-driver NixOS desktop ("Frieren") — `tmpfs` root via `preservation`, LUKS + LVM + Btrfs on `/dev/nvme0n1` (`_disko.nix`), Lanzaboote Secure Boot, `firewalld` (Fedora Workstation), Umbriel + Noctalia, and EasyEffects presets (`presets/`).

Deploy: `just switch` (or `sudo nixos-rebuild switch --flake .#V15`). If Secure Boot keys aren't generated yet, run `sudo sbctl create-keys` before the first switch, then `sudo sbctl enroll-keys --microsoft` once booted.
