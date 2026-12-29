# Home Manager Modules

User-level modules registering `flake.modules.homeManager.<name>`, bundled into `flake.modules.homeManager.default` by [default.nix](default.nix).

- `apps/` — brave, discord, git, micro, aria2, prismlauncher
- `desktop/` — Umbriel (`umbriel/`), Noctalia (`noctalia/`), GTK/Qt theme, XDG MIME defaults
- `services/` — EasyEffects (`V15` presets & autoload)
- `terminal/` — fish, kitty

Add new modules under any subfolder and append `inputs.self.modules.homeManager.<name>` to `default.nix`.
