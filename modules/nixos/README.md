# NixOS Modules

Every `.nix` file here self-registers as `flake.modules.nixos.<name>` via `import-tree`. Nothing goes live on a host until it's listed in that host's `profile.nix` (or `hosts/base.nix`).

- `core/` — boot, nix settings, secrets, user
- `desktop/` — greeter, desktop packages, fonts, gaming, Brave policies
- `hardware/` — audio, display, gpu, power
- `network/` — NetworkManager, systemd-resolved (NextDNS), firewall
- `services/` — podman, libvirt, persistence, tailscale, system daemons
