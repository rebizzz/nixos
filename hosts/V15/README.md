# V15

Daily-driver NixOS desktop ("Frieren") — `tmpfs` root via `preservation`, LUKS + LVM + Btrfs on `/dev/nvme0n1` (`_disko.nix`), Umbriel + Noctalia, EasyEffects presets (`presets/`).

Deploy: `just switch` (or `sudo nixos-rebuild switch --flake .#V15`).
