# Modules

Everything that builds the NixOS and Home Manager configuration lives here, organized by what it
configures rather than by host. See the flake root [README](../README.md) for the big picture.

## Current Structure

```
modules/
├── nixos/    # NixOS modules, one per file, see nixos/README.md
└── home/     # Home Manager modules, see home/README.md
```

## How It Fits Together

`flake.nix` itself is nearly empty, just inputs plus `import-tree` over `./flake`, `./hosts`, and
`./modules`. Every `.nix` file under `modules/` registers itself as `flake.modules.nixos.<name>` or
`flake.modules.homeManager.<name>` (the dendritic pattern), while `hosts/` assembles those
registered modules into the actual `nixosConfigurations`.

Files prefixed with `_` (e.g. `_disko.nix`, `_hardware.nix`) are plain data, not flake-parts
modules; `import-tree` skips them and each host imports them by path instead.
