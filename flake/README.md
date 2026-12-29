# Flake Wiring

Non-host flake outputs picked up from `flake/`:

- [flake-parts.nix](flake-parts.nix) — `systems`, `alejandra` formatter, `default` dev shell (bootstrap, lint, Secure Boot, disk tools, and `fzf` for script menus), and `secret` dev shell.
- [checks.nix](checks.nix) — `checks.user-smoke`, a minimal NixOS VM test verifying user/wheel setup (`nix build .#checks.x86_64-linux.user-smoke`).

The default dev shell includes `git`, `jq`, `just`, `nh`, `sops`, `age`, `ssh-to-age`, `sbctl`, `rsync`, `alejandra`, `statix`, `deadnix`, `shfmt`, `shellcheck`, and `fzf`. Scripts rely on it for `jq`/`fzf`/`rsync`/`sbctl`; enter it with `nix develop` or `direnv`. See [scripts/README.md](../scripts/README.md) for flags, environment variables, and failure logs.
