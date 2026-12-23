# Modules

Shared configuration imported by hosts:

- [`nixos/`](nixos/README.md) — system modules registering `flake.modules.nixos.<name>`
- [`home/`](home/README.md) — Home Manager modules registering `flake.modules.homeManager.<name>`

Files prefixed with `_` are plain Nix files skipped by `import-tree` and imported directly.
