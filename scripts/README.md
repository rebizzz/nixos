# Scripts

Interactive helpers for bootstrapping, partitioning, installing, and rebuilding
this flake. They share `scripts/common.sh` for prompts, validation, spinners,
atomic writes, cleanup traps, and Nix helpers.

## Mental model

```text
just new-host <name>     create hosts/<name>/ (profile + disko layout + hardware)
just disko --host <name>  destroy/format/mount disk, write _hardware.nix, stage age key
just install --host <name> nixos-install, passwords/persistence, copy repo to target
just rebuild [--host <name>] check flake + switch the running machine
```

State between `disko` and `install` is stored privately at
`${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/nixos-scripts-<uid>/last-disko-host`.
The legacy `/tmp/.last-disko-host` file is read once for compatibility and
removed on the next successful `disko`.

Long-running commands hide output behind a spinner on a TTY. On failure, the
last 80 lines are printed and the full log is preserved at a printed path
(usually `/tmp/nixos-script-log.XXXXXX`); successful runs delete their log.

## Quick reference

| Script | Purpose | Flags |
| --- | --- | --- |
| `scripts/new-host.sh` | Scaffold `hosts/<name>/` atomically | `--profile minimal\|desktop`, `--layout <name>`, `--disk`/`--device <dev>`, `--mutable`, `--no-mutable`, `--from-mnt`, `--no-from-mnt`, `-y/--yes`, `-n/--dry-run`, `-v/--verbose`, `-h/--help` |
| `scripts/disko.sh` | Partition/format/mount target disk, generate hardware config, stage age key | `--host <name>`, `--device <dev>`, `--age-key <file>`, `-y/--yes`, `-n/--dry-run`, `-v/--verbose`, `-h/--help` |
| `scripts/install.sh` | Install NixOS, set passwords/persist users, copy repo | `--host <name>`, `-y/--yes`, `-n/--dry-run`, `-v/--verbose`, `-h/--help` |
| `scripts/rebuild.sh` | Check flake and switch running host (`nh` if installed, else `nixos-rebuild`) | `--host <name>`, `-y/--yes`, `-n/--dry-run`, `-v/--verbose`, `-h/--help` |

All scripts support `--help` with the exact flag list and examples. `just`
passes recipe arguments through, so `just disko --host V15 --dry-run` works the
same as `scripts/disko.sh --host V15 --dry-run`.

### Dual-mode examples

```bash
# Preview without changing files or disks
just new-host --profile minimal --layout tmpfs-luks-btrfs --disk /dev/sda --mutable --yes --dry-run vps1
just disko --host V15 --device /dev/nvme0n1 --dry-run
just install --host V15 --dry-run
just rebuild --host V15 --dry-run

# Scriptable runs (still destructive: review dry-run first)
just new-host --profile minimal --layout tmpfs-luks-btrfs --disk /dev/sda --mutable --yes vps1
just disko --host V15 --device /dev/nvme0n1 --age-key ~/age-keys.txt --yes
just install --host V15 --yes
just rebuild --host V15 --yes
```

Notes:

- `-y/--yes` auto-accepts confirmations and uses interactive defaults where a
  prompt has them. `install` on a `mutableUsers = true` host still needs a real
  TTY to run `passwd`; dry-run works without one.
- `disko --yes` overwrites an existing `hosts/<name>/_hardware.nix`. Without
  `--yes` it defaults to keeping your tuned hardware file.
- `disko` prompts for a LUKS passphrase twice whenever the layout contains a
  `luks` node, writes a temporary 0600 key file, and restores `_disko.nix` on
  exit/interrupt (including removing `host.disk.luksPasswordFile`).
- `install` refuses to continue on `mutableUsers = false` hosts without a valid
  sops age key (`AGE-SECRET-KEY-1` line) at
  `/mnt/persistent/etc/sops/age/keys.txt`; this prevents lockout.
- `install` verifies the mutable user's password status is usable (`P`) before
  finishing and warns about root remaining locked (expected by default).
- `-n/--dry-run` validates prerequisites, host config, disk availability, and
  age-key path, then prints the plan. It never writes files or touches disks.
- `-v/--verbose` streams command output instead of hiding it.

### Environment variables

| Variable | Effect |
| --- | --- |
| `NO_COLOR=1` | Disable ANSI color |
| `FORCE_COLOR=1` | Force ANSI color when output is not a TTY |
| `ASSUME_YES=1` | Same as `--yes` |
| `DRY_RUN=1` | Same as `--dry-run` |
| `VERBOSE=1` | Same as `--verbose` |
| `MNT_ROOT=/mnt` | Root mountpoint used by `disko`/`install` |
| `TMPDIR=/tmp` | Location for temporary files and failure logs |
| `XDG_RUNTIME_DIR` | Preferred parent for the private state directory |

`fzf` is optional; when present in an interactive TTY, host/layout/profile
menus get fuzzy filtering and arrow keys. Otherwise the scripts fall back to a
numbered ANSI menu that also accepts filter text (Ctrl-C aborts). The default
dev shell includes `fzf`.

## Manual workflow (from a fresh git clone)

On the NixOS ISO, clone the repo and enter the dev shell so `jq`, `just`,
`shfmt`, `shellcheck`, `fzf`, and the other bootstrap tools are on `PATH`:

```bash
git clone https://github.com/rebizzz/nixos /tmp/nixos
cd /tmp/nixos
nix develop
```

1. **Scaffold** a host if it doesn't exist yet:
   `just new-host V16` (interactive) or pass flags from the table above.
2. **Prepare the disk** (destructive): `just disko --host V16`. Review the
   summary card, type `YES`, then let it generate `_hardware.nix` and stage the
   age key when prompted (or pass `--age-key`).
3. **Install**: `just install --host V16`. Review the card, type `YES`, set
   passwords when prompted if the host uses mutable users, then reboot.

For remote machines, `just anywhere <host> root@<ip>` runs `nixos-anywhere`
against the flake (the host needs existing SSH access and keys).

## Recovery & troubleshooting

| Symptom | Meaning / exact recovery |
| --- | --- |
| `sudo authentication failed` / dry-run warns sudo is needed | Run from an interactive terminal and pre-authenticate with `sudo -v`, then re-run. Non-interactive `--yes` runs still require valid sudo credentials. |
| `/mnt is already mounted` from `disko` | `mountpoint /mnt && sudo umount -R /mnt`, then re-run `just disko --host <name>`. |
| `Target disk ... is in use` | Inspect with `lsblk -o NAME,TYPE,MOUNTPOINTS /dev/<disk>`. Unmount targets with `sudo umount -R /mnt`, close mappings with `sudo cryptsetup close <name>`, deactivate volume groups with `sudo vgchange -an <vg>`, then re-run. |
| `Failed to evaluate ...` or flake errors | Run `just check` (`nix flake check --no-build`) for full diagnostics, fix the Nix error, then re-run. |
| `mutableUsers = false` and age key `missing`/`empty`/`invalid` | Copy a valid key containing `AGE-SECRET-KEY-1`: `sudo install -Dm600 /path/to/keys.txt /mnt/persistent/etc/sops/age/keys.txt`; verify with `sudo grep -c '^AGE-SECRET-KEY-1' /mnt/persistent/etc/sops/age/keys.txt`; re-run `just install --host <name>`. If lost, recover from your offline backup; `just secret` is for editing once booted. |
| `disko` interrupted or killed during LUKS setup | Check for a leftover line with `grep luksPasswordFile hosts/<name>/_disko.nix`. Remove it with `sed -i '/host\\.disk\\.luksPasswordFile/d' hosts/<name>/_disko.nix` (or `git checkout -- hosts/<name>/_disko.nix` if you did not intend a device change). Remove stale temp dirs shown by `ls -d /tmp/disko-luks.* 2>/dev/null` only after confirming they are yours. |
| Hardware config stale or wrong | Run `just disko --host <name>` again, or regenerate manually: `sudo nixos-generate-config --no-filesystems --show-hardware-config --root /mnt > hosts/<name>/_hardware.nix`. |
| Secure Boot keys missing | Allow `just install` to create them (requires `sbctl` in `PATH`, included in the dev shell), or manually: `sudo mkdir -p /mnt/persistent/var/lib/sbctl && sudo sbctl create-keys -d /mnt/persistent/var/lib/sbctl/GUID -e /mnt/persistent/var/lib/sbctl/keys`, then re-run `just install --host <name>`. After first boot: `sudo sbctl enroll-keys --microsoft`. Alternative: install `minimal` first, run `sudo sbctl create-keys`, then switch. |
| Locked out / password not set | For mutable users: `sudo nixos-enter --root /mnt -- passwd <user>`; verify with `sudo nixos-enter --root /mnt -- passwd -S <user>` (expect `P`). Re-run `just install --host <name>` to finish remaining steps. For sops-managed users, see the age-key row. |
| `--dry-run` build/check skipped in `rebuild` | Dry-run prints the plan without running the flake check or switching; run `just check` to verify the flake. |
| Need the full failure log | The failed command prints `Full log preserved at: <path>`; list recent logs with `ls -lt /tmp/nixos-script-log.* 2>/dev/null | head`. |
| Wrong remembered host | Inspect `cat "${XDG_RUNTIME_DIR:-/tmp}/nixos-scripts-$(id -u)/last-disko-host"`; remove that file to clear the default, or pass `--host <name>` explicitly. |
| Rebuild regression | Roll back with `sudo nixos-rebuild switch --rollback` (or `just switch` after checking out a good revision). |
