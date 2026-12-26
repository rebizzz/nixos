#!/usr/bin/env bash
set -euo pipefail

GREEN='\e[1;32m'
RED='\e[1;31m'
YELLOW='\e[1;33m'
BLUE='\e[1;34m'
NC='\e[0m'

info() { echo -e "${BLUE}[INFO]${NC} $*" >&2; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*" >&2; }
error() {
  echo -e "${RED}[ERROR]${NC} $*" >&2
  exit 1
}
success() { echo -e "${GREEN}[OK]${NC} $*" >&2; }

require_cmds() {
  for cmd in "$@"; do
    command -v "$cmd" &>/dev/null || error "Missing required command: $cmd"
  done
}

nix_eval() {
  nix --extra-experimental-features "nix-command flakes" eval "$@"
}

generate_hardware_config() {
  local target_file="$1"
  local root_dir="${2:-/mnt}"
  local hw_out hw_tmp

  hw_out="$(sudo nixos-generate-config --no-filesystems --show-hardware-config --root "$root_dir")"
  [[ -n $hw_out ]] || error "Generated hardware configuration was empty."

  hw_tmp="$(mktemp "${target_file}.XXXXXX")"
  if printf '%s\n' "$hw_out" >"$hw_tmp" && chmod 0644 "$hw_tmp" && mv "$hw_tmp" "$target_file"; then
    return 0
  fi
  rm -f "$hw_tmp"
  error "Failed to write hardware configuration to $target_file."
}

discover_hosts() {
  local flake_ref="${1:-${FLAKE_ROOT:-.}}"
  local json
  if ! json=$(nix_eval --json "${flake_ref}#nixosConfigurations" --apply builtins.attrNames 2>/dev/null); then
    error "Failed to list nixosConfigurations from '$flake_ref'."
  fi
  mapfile -t DISCOVERED_HOSTS < <(jq -r '.[]' <<<"$json")
  if ((${#DISCOVERED_HOSTS[@]} == 0)); then
    error "No nixosConfigurations found in flake."
  fi
}

select_host() {
  local prompt="${1:-Select target host configuration:}"
  local flake_ref="${2:-${FLAKE_ROOT:-.}}"
  discover_hosts "$flake_ref"
  echo -e "${BLUE}${prompt}${NC}" >&2
  for i in "${!DISCOVERED_HOSTS[@]}"; do
    echo "  $((i + 1)). ${DISCOVERED_HOSTS[$i]}" >&2
  done
  local choice
  read -r -p "Choice (number): " choice
  if [[ ! $choice =~ ^[0-9]+$ ]] || ((choice < 1 || choice > ${#DISCOVERED_HOSTS[@]})); then
    error "Invalid host choice."
  fi
  echo "${DISCOVERED_HOSTS[$((choice - 1))]}"
}
