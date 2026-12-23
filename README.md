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
flake/     flake-parts wiring (formatter, devShell, VM checks)
hosts/     per-machine entrypoints and hardware/disk configs (hosts/V15/)
modules/   reusable NixOS (nixos/) and Home Manager (home/) modules
secrets/   sops-nix encrypted secrets
assets/    wallpapers and user avatar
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
| **Secrets** | [sops-nix][sops-nix] + `age` |
| **Containers** | Podman |

## Install

```bash
# 1. Boot the NixOS ISO, connect to Wi-Fi, clone this repo
git clone https://github.com/rebizzz/nixos /tmp/nixos && cd /tmp/nixos

# 2. Partition & format disks (replace <host>, e.g. V15)
sudo nix run github:nix-community/disko/latest -- --mode disko --flake .#<host>

# 3. Restore the age key for sops-nix
sudo install -Dm600 /path/to/keys.txt /mnt/persistent/etc/sops/age/keys.txt

# 4. Install & reboot
sudo nixos-install --flake .#<host> --no-root-passwd && sudo reboot
```

Day to day (`direnv` loads `sops`, `age`, `just`):

```bash
just switch   # nh os switch .
just check    # nix flake check --no-build
just fmt      # alejandra
just update   # nix flake update
just gc       # collect generations > 30d
```

[MIT](LICENSE) — built on [dendritic][dendritic] & [NixOS & Flakes Book](https://nixos-and-flakes.thiscute.world/).

[Umbriel]: https://github.com/noctalia-dev/umbriel
[Noctalia]: https://github.com/noctalia-dev/noctalia
[noctalia-greeter]: https://github.com/noctalia-dev/noctalia-greeter
[kitty]: https://sw.kovidgoyal.net/kitty/
[Fish]: https://fishshell.com/
[sops-nix]: https://github.com/Mic92/sops-nix
[flake-parts]: https://flake.parts/
[import-tree]: https://github.com/vic/import-tree
[dendritic]: https://github.com/mightyiam/dendritic
