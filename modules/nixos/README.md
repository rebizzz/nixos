# NixOS Modules

Every `.nix` file here self-registers as `flake.modules.nixos.<name>` via `import-tree`. Nothing goes live on a host until it's listed in that host's `profile.nix` (or `hosts/base.nix`).

- `core/` — boot, memory, secureboot, nix settings, nix-ld, secrets, tools, user
- `desktop/` — greeter, desktop session & portals, fonts, gaming, Brave policies
- `hardware/` — audio, gpu, power
- `network/` — NetworkManager, systemd-resolved (NextDNS), `firewalld` (Fedora Workstation)
- `services/` — podman, libvirt, persistence, openssh, tailscale, system daemons
