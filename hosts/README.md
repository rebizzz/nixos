# Hosts

Per-machine configs. [base.nix](base.nix) holds what every host shares (`disko`, `preservation`, `sops-nix`, `nix`, `user`, `secrets`), and each subdirectory imports the modules it actually runs via `profile.nix` and `default.nix`.

| Host | Hardware | Notes |
| --- | --- | --- |
| [`V15`](V15/README.md) | Intel laptop, NVMe (LUKS + LVM + Btrfs) | Daily driver ("Frieren") — `tmpfs` root, Umbriel + Noctalia |

## Adding a host

1. Copy an existing host directory under `hosts/<name>/` and replace `_disko.nix` and `_hardware.nix` (`nixos-generate-config`).
2. Update `profile.nix` and `default.nix` (`networking.hostName`, disk/resume device, user password secret).
3. Add the host's `age` public key to `.sops.yaml` and run `sops updatekeys secrets/secrets.yaml`.
