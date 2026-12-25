# Hosts

Per-machine configs. [base.nix](base.nix) holds what every host shares (`disko`, `preservation`, `sops-nix`, `nix`, `nix-ld`, `user`, `secrets`, `direnv`, `btop`), and each subdirectory imports the modules it actually runs via `profile.nix` and `default.nix`.

| Host | Hardware | Notes |
| --- | --- | --- |
| [`V15`](V15/README.md) | Intel laptop, NVMe (LUKS + LVM + Btrfs) | Daily driver ("Frieren") — `tmpfs` root, Umbriel + Noctalia, Lanzaboote |
| `minimal` | Generic `x86_64` (`tmpfs` + LUKS + Btrfs) | Lean bootstrap host for low-RAM ISO installs and headless boxes |

## Adding a host

Run `just new-host <name>` to scaffold `hosts/<name>/`, or do it by hand:

1. Copy an existing host directory under `hosts/<name>/` and pick a layout from `lib/disko/`.
2. Update `profile.nix`, `default.nix`, and `_hardware.nix` (`nixos-generate-config --no-filesystems --show-hardware-config`).
3. If you want a per-host password or secret, add the host's `age` public key to `.sops.yaml`, set `myConfig.user.passwordSecret`, and run `sudo -E sops updatekeys secrets/secrets.yaml`.
