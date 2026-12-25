#!/usr/bin/env bash
set -euo pipefail

FLAKE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/common.sh
source "$FLAKE_ROOT/scripts/common.sh"

require_cmds nix jq nixos-install

mountpoint -q /mnt || error "/mnt is not mounted. Run 'just disko' first."

selected_host="$(select_host "Select host configuration to install:")"

age_key="/mnt/persistent/etc/sops/age/keys.txt"
if [[ ! -f $age_key ]]; then
  warn "sops-nix age key not found at $age_key."
  read -r -p "Continue anyway? (y/N): " confirm
  [[ $confirm =~ ^[Yy]$ ]] || error "Install aborted. Place your age key at $age_key first."
fi

info "Starting nixos-install for $selected_host..."
sudo nixos-install --no-root-passwd --flake "$FLAKE_ROOT#$selected_host"
success "Install complete for $selected_host. Safe to reboot."
