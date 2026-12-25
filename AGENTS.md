# Notes for Agents

- Everything under `flake/`, `hosts/`, and `modules/` is auto-imported by `import-tree` unless the filename starts with `_` (like `_disko.nix` or `_hardware.nix`). Shared disko layouts live in `lib/disko/`.
- Run `nix fmt` and `nix flake check --no-build` after editing. Stage new files with `git add` first or flakes won't see them.
- Build before switching (`just build` / `nh os build .`). If switching from inside a service/agent cgroup, use `sudo systemd-run --working-directory="$PWD" "$(command -v nixos-rebuild)" switch --flake .#$(hostname)` so switching doesn't kill the session.
- Never decrypt, read, or print `secrets/secrets.yaml` in plaintext. Use `just secret` (`nix develop .#secret`) if keys need editing.
