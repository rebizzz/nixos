# Hosts

This directory contains one subdirectory per machine. Each host directory wires together the
shared `base` module (in `base.nix`, one level up) with whichever system modules that host needs,
plus its own hardware/disk layout.

## Current Host Inventory

| Host                    | Platform | Hardware                                | Role                 | Status    |
| ----------------------- | -------- | --------------------------------------- | -------------------- | --------- |
| [`V15`](V15/README.md)  | NixOS    | Intel laptop, NVMe (LUKS + LVM + Btrfs) | Daily-driver desktop | ✅ Active |

- **`V15`**: `tmpfs` root wiped on every reboot, Umbriel + Noctalia desktop, home-manager, `networking.hostName = "V15"`.

Files prefixed with `_` (`_host.nix`, `_disko.nix`, `_hardware.nix`) are plain data/host modules,
not flake-parts modules. `import-tree` skips them, so each host's `default.nix` imports them
explicitly by path instead.

## Naming Conventions

Codenamed after *Frieren: Beyond Journey's End*, while `networking.hostName` matches the target host (`V15`):

- **`V15`**: "Frieren", the one who takes the long view.

## How Module Wiring Works

`V15` imports `inputs.self.modules.nixos.base` (defined in `base.nix`), which carries what's
shared across the system: disko/preservation/sops-nix, direnv, and the `nix`/`secrets`/`user`
modules.

Every other system module the host needs is aggregated into one named module,
`V15/profile.nix` defines `V15-profile`, importing every desktop module (`audio`, `boot`,
`desktop`, `gpu`, and so on) plus `base`. `V15/default.nix` then references just that one
profile module, plus home-manager and `_disko.nix`/`_hardware.nix`.

A new `.nix` file under `modules/nixos/` registers itself (dendritic pattern, see
[../modules/nixos/README.md](../modules/nixos/README.md)), but isn't live on the host until you add
it to `V15/profile.nix` by name. This is more typing than an exclude list, but it means you can
diff the aggregator and see exactly what's on the host, no separate exclusion list to keep in sync.

## Adding a New Host

1. Create a new subdirectory under `hosts/` with `_disko.nix`
   (adapt `V15/_disko.nix` to the target's actual disks) and `_hardware.nix` (regenerate with
   `nixos-generate-config` run on the target).
2. Create a `profile.nix` aggregator for the new host (copy `V15/profile.nix` as a starting
   point) listing the modules it needs, and a `default.nix` that sets `networking.hostName` and references it.
3. Add the new host's age/ssh public key to `.sops.yaml` and run
   `sops updatekeys secrets/secrets.yaml`.
4. Install with [nixos-anywhere](https://github.com/nix-community/nixos-anywhere) or the standard
   disko + `nixos-install` flow described in the repo root README.
