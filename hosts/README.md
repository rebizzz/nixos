# Hosts

Per-machine configs. [base.nix](base.nix) holds what every host shares (`disko`, `preservation`, `sops-nix`, `nix`, `nix-ld`, `user`, `secrets`, `direnv`, `btop`), and each subdirectory imports the modules it actually runs via `profile.nix` and `default.nix`.

| Host | Hardware | Notes |
| --- | --- | --- |
| [`V15`](V15/README.md) | Intel laptop, NVMe (LUKS + LVM + Btrfs) | Daily driver ("Frieren") — `tmpfs` root, Umbriel + Noctalia, Lanzaboote |
| `minimal` | Generic `x86_64` (`tmpfs` + LUKS + Btrfs) | Lean bootstrap host for low-RAM ISO installs and headless boxes |

## Adding a host

Run `just new-host <name>` (or `bash scripts/new-host.sh --help`) to scaffold `hosts/<name>/` atomically:

```bash
# interactive
just new-host vps1

# scriptable / preview
just new-host --profile minimal --layout tmpfs-luks-btrfs --disk /dev/sda --mutable --dry-run vps1
just new-host --profile minimal --layout tmpfs-luks-btrfs --disk /dev/sda --mutable --yes vps1
```

The script writes `_disko.nix`, `profile.nix`, `default.nix`, and either generates `_hardware.nix` from a mounted `/mnt` or writes a placeholder (regenerate later with `just disko --host <name>`). On any failure or interrupt, the temporary staging directory is removed and existing hosts are left untouched. Review the generated files and run `just check` before the first `just disko --host <name>`.

Manual alternative:

1. Copy an existing host directory under `hosts/<name>/` and pick a layout from `lib/disko/`.
2. Update `profile.nix`, `default.nix`, and `_hardware.nix` (`sudo nixos-generate-config --no-filesystems --show-hardware-config --root /mnt`).
3. If you want a per-host password or secret, add the host's `age` public key to `.sops.yaml`, set `myConfig.user.passwordSecret`, and run `sudo -E sops updatekeys secrets/secrets.yaml` (or `just secret`).

See [scripts/README.md](../scripts/README.md) for the full `new-host`/`disko`/`install` workflow, dry-run behavior, and recovery steps.
