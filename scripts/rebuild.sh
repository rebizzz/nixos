#!/usr/bin/env bash
set -euo pipefail

FLAKE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/common.sh
source "$FLAKE_ROOT/scripts/common.sh"

require_cmds nix jq

info "Checking flake..."
nix --extra-experimental-features "nix-command flakes" flake check --no-build "$FLAKE_ROOT"

current_host="$(uname -n)"
discover_hosts "$FLAKE_ROOT"

target_host=""
for h in "${DISCOVERED_HOSTS[@]}"; do
  if [[ $h == "$current_host" ]]; then
    target_host="$h"
    break
  fi
done

if [[ -z $target_host ]]; then
  target_host="$(select_host "Current host '$current_host' not in flake. Choose host to rebuild:" "$FLAKE_ROOT")"
fi

info "Rebuilding $target_host..."
if command -v nh &>/dev/null; then
  nh os switch "$FLAKE_ROOT" -H "$target_host"
else
  sudo nixos-rebuild switch --flake "$FLAKE_ROOT#$target_host"
fi
