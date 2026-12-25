# Flake Wiring

Non-host flake outputs picked up from `flake/`:

- [flake-parts.nix](flake-parts.nix) — `systems`, `alejandra` formatter, `default` dev shell (bootstrap, lint, and sops tools), and `secret` dev shell.
- [checks.nix](checks.nix) — `checks.V15-boots`, a minimal NixOS VM test verifying user/wheel setup (`nix build .#checks.x86_64-linux.V15-boots`; skipped by `nix flake check --no-build`).
