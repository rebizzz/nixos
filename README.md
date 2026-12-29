<h2 align="center">ReBiz's NixOS Config</h2>

<p align="center">
  <img src="assets/preview.png" width="640" alt="Desktop preview" />
</p>

<p align="center">
  <a href="https://nixos.org/"><img src="https://img.shields.io/badge/NixOS-unstable-5277C3?style=for-the-badge&logo=nixos&logoColor=white" alt="NixOS"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-green.svg?style=for-the-badge" alt="License: MIT"></a>
</p>

Personal NixOS & Home Manager flake built around [flake-parts][flake-parts] and [import-tree][import-tree]. Ephemeral `tmpfs` root wiped on every boot via `preservation`, secrets handled with `sops-nix` + `age`, and partitioning managed declaratively with `disko`.

> [!WARNING]
> This repo is tailored to my hardware (`_disko.nix`, `_hardware.nix`, `age`-encrypted `secrets/`). Borrow whatever modules you want, don't flash it verbatim.

## Layout

```text
flake/     flake-parts wiring (formatter, devShells, VM checks)
hosts/     per-machine entrypoints and hardware/disk configs (hosts/V15/, hosts/minimal/)
lib/       shared disko disk layouts (tmpfs-luks-btrfs, tmpfs-btrfs, single-device-ext4)
modules/   reusable NixOS (nixos/) and Home Manager (home/) modules
scripts/   interactive bootstrap, disko, install, and host scaffolding scripts
secrets/   sops-nix encrypted secrets
assets/    desktop preview, wallpaper, and user avatar
```

Files starting with `_` are ignored by `import-tree` and imported explicitly where needed.

## Stack

| Part | Setup |
| --- | --- |
| **Compositor** | [Umbriel][Umbriel] |
| **Shell / Bar** | [Noctalia][Noctalia] + [noctalia-greeter][noctalia-greeter] |
| **Terminal** | [kitty][kitty] + [Fish][Fish] |
| **Audio** | PipeWire + EasyEffects (`presets/` per host) |
| **Browser** | Brave Origin (policy-locked) |
| **Storage** | `tmpfs` root + `preservation` over LUKS / LVM / Btrfs |
| **Boot** | `systemd-boot` / [Lanzaboote][Lanzaboote] (Secure Boot) |
| **Firewall** | `firewalld` (Fedora Workstation rules) |
| **Secrets** | [sops-nix][sops-nix] + `age` |
| **Containers** | Podman |

## Install

On a NixOS ISO, connect to the network (e.g. `nmtui`), clone the repo into a temporary path, and enter the dev shell (includes `just`, `jq`, `fzf`, `sbctl`, `rsync`, and the linters):

```bash
git clone https://github.com/rebizzz/nixos /tmp/nixos && cd /tmp/nixos
nix develop

# 2. Scaffold a host if needed, partition disks, generate _hardware.nix, and place the age key
just new-host <host>
just disko --host <host>

# 3. Install & reboot (use `minimal` first on low-RAM ISOs, then switch after booting)
just install --host <host> && sudo reboot
```

Every script has interactive prompts, `--help` for flags, and a `--dry-run` preview. `just new-host`, `just disko`, and `just install` prompt for missing values, show a summary before destructive steps, and require typing `YES` (or `--yes` for automation). See [scripts/README.md](scripts/README.md) for the full flow, environment variables, and recovery commands.

For remote Linux boxes or VPSes over SSH:

```bash
just anywhere <host> root@<ip>
```

Day to day (`direnv` loads the default dev shell):

```bash
just rebuild               # check flake + auto-detect host + switch with nh
just rebuild --dry-run     # print the plan without checking/switching
just rebuild --host <name> # check flake + switch a specific host
just switch                # nh os switch . directly
just secret              # enter the sops/age shell
just check               # nix flake check --no-build
just fmt                 # alejandra
just update              # nix flake update
just gc                  # collect generations > 30d
```

Troubleshooting and recovery (mounts, stale LUKS config, age keys, lockout, Secure Boot) are collected in [scripts/README.md](scripts/README.md#recovery--troubleshooting).

[MIT](LICENSE) — built on [dendritic][dendritic] & [NixOS & Flakes Book](https://nixos-and-flakes.thiscute.world/).

[Umbriel]: https://github.com/noctalia-dev/umbriel
[Noctalia]: https://github.com/noctalia-dev/noctalia
[noctalia-greeter]: https://github.com/noctalia-dev/noctalia-greeter
[kitty]: https://sw.kovidgoyal.net/kitty/
[Fish]: https://fishshell.com/
[Lanzaboote]: https://github.com/nix-community/lanzaboote
[sops-nix]: https://github.com/Mic92/sops-nix
[flake-parts]: https://flake.parts/
[import-tree]: https://github.com/vic/import-tree
[dendritic]: https://github.com/mightyiam/dendritic
