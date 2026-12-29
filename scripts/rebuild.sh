#!/usr/bin/env bash
set -euo pipefail

FLAKE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/common.sh
source "$FLAKE_ROOT/scripts/common.sh"

usage() {
  cat <<'EOF'
Usage: rebuild.sh [OPTIONS]

Check the flake, pick the host (auto-detected from hostname when possible),
and switch to it with nh or nixos-rebuild.

Options:
  --host <name>      Override the detected host configuration
  -y, --yes          Skip the final switch confirmation
  -n, --dry-run      Run checks, print the detected host/command, do not switch
  -v, --verbose      Stream command output instead of hiding it
  -h, --help         Show this help
EOF
}

host_arg=''
while (($# > 0)); do
  case "$1" in
  -h | --help)
    usage; exit 0
    ;;
  -y | --yes) ASSUME_YES=1 ;;
  -n | --dry-run) DRY_RUN=1 ;;
  -v | --verbose) UI_VERBOSE=1 ;;
  --host)
    [[ $# -ge 2 ]] || fail "--host requires a host name."
    host_arg="$2"; shift
    ;;
  -*) fail "Unknown option: $1" "Run 'scripts/rebuild.sh --help' for usage." ;;
  *) fail "Unexpected argument: $1" "Run 'scripts/rebuild.sh --help' for usage." ;;
  esac
  shift
done

ui_banner "Rebuild NixOS" "Check flake -> resolve host -> switch"

step 1 4 "Preflight"
require_cmds nix jq
if ((DRY_RUN == 0)); then
  require_sudo
fi

step 2 4 "Check flake"
run_logged "Flake check (nix flake check --no-build)" \
  nix --extra-experimental-features "nix-command flakes" flake check --no-build "$FLAKE_ROOT"
if ((DRY_RUN == 0)); then success "Flake check passed."; fi

step 3 4 "Resolve host"
current_host="$(uname -n)"
if [[ -n $host_arg ]]; then
  resolve_target_host target_host "$host_arg" "Choose host configuration to rebuild:" 0 1 "$FLAKE_ROOT"
  info "Using requested host: $target_host"
elif discover_hosts "$FLAKE_ROOT" && host_in_list "$current_host"; then
  target_host="$current_host"
  success "Detected host configuration: $target_host"
else
  warn "Current hostname '$current_host' has no matching nixosConfiguration."
  resolve_target_host target_host "" "Choose host configuration to rebuild:" 0 0 "$FLAKE_ROOT" || abort "Rebuild cancelled."
fi

if command -v nh >/dev/null 2>&1; then
  rebuild_cmd=(nh os switch "$FLAKE_ROOT" -H "$target_host")
elif ((EUID == 0)); then
  rebuild_cmd=(nixos-rebuild switch --flake "$FLAKE_ROOT#$target_host")
else
  rebuild_cmd=(sudo nixos-rebuild switch --flake "$FLAKE_ROOT#$target_host")
fi

step 4 4 "Switch"
ui_summary "Rebuild plan" \
  "Host=$target_host" \
  "Current hostname=$current_host" \
  "Flake=$FLAKE_ROOT" \
  "Command=$(format_cmd "${rebuild_cmd[@]}")"

if ((DRY_RUN)); then
  info "Dry-run: not switching."
  hint "Would run: $(format_cmd "${rebuild_cmd[@]}")"
  exit 0
fi

if ! confirm "Switch to '$target_host' now?" Y "Builds first and activates only if the build succeeds."; then
  abort "Rebuild cancelled; system left unchanged."
fi

sudo_refresh
if ((UI_TTY)); then
  "${rebuild_cmd[@]}"
else
  run_logged "Rebuilding and switching to $target_host" "${rebuild_cmd[@]}"
fi
success "Switched to $target_host."
hint "Rollback if needed: sudo nixos-rebuild switch --rollback"
