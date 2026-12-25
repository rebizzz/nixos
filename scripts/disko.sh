#!/usr/bin/env bash
set -euo pipefail

FLAKE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/common.sh
source "$FLAKE_ROOT/scripts/common.sh"

LAST_DISK_HOST_FILE="/tmp/.last-disko-host"
key_dir=""
key_file=""
disko_file=""
in_git=false

if command -v git &>/dev/null && git -C "$FLAKE_ROOT" rev-parse --is-inside-work-tree &>/dev/null; then
  in_git=true
fi

cleanup() {
  if [[ -n $disko_file && -f $disko_file ]] && grep -q 'host\.disk\.luksPasswordFile' "$disko_file"; then
    sed -i '/host\.disk\.luksPasswordFile/d' "$disko_file"
    if [[ $in_git == true ]]; then
      git -C "$FLAKE_ROOT" add "$disko_file" >/dev/null 2>&1 || true
    fi
  fi
  if [[ -n $key_dir && -d $key_dir ]]; then
    rm -rf "$key_dir"
    info "Cleaned up temporary LUKS key."
  fi
}
trap cleanup EXIT

require_cmds nix jq lsblk nixos-generate-config

selected_host="$(select_host "Select target host to partition and prepare:" "$FLAKE_ROOT")"

host_dir="$FLAKE_ROOT/hosts/$selected_host"
disko_file="$host_dir/_disko.nix"
[[ -f $disko_file ]] || error "Missing $disko_file"

echo
lsblk -d -o NAME,SIZE,MODEL,TYPE
echo
info "Current $disko_file:"
cat "$disko_file"
echo

read -r -p "Override disk device (leave blank to keep current)? " new_device
if [[ -n $new_device ]]; then
  [[ $new_device == /* ]] || new_device="/dev/$new_device"
  [[ -b $new_device ]] || error "Block device not found: $new_device"
  escaped_device="${new_device//\\/\\\\}"
  escaped_device="${escaped_device//&/\\&}"
  escaped_device="${escaped_device//|/\\|}"
  if grep -q 'host\.disk\.device' "$disko_file"; then
    sed -i "s|host\.disk\.device = \".*\";|host.disk.device = \"${escaped_device}\";|" "$disko_file"
  else
    sed -i "$ i\\  host.disk.device = \"${escaped_device}\";" "$disko_file"
  fi
fi

if [[ $in_git == true ]]; then
  git -C "$FLAKE_ROOT" add "$disko_file"
fi

uses_luks=false
if nix_eval --json "$FLAKE_ROOT#nixosConfigurations.$selected_host.config.disko.devices" 2>/dev/null |
  jq -e '.. | objects | select(.type? == "luks")' >/dev/null; then
  uses_luks=true
fi

if [[ $uses_luks == true ]]; then
  echo -e "${RED}LUKS encryption detected. Set the disk encryption passphrase:${NC}"
  key_dir="$(mktemp -d)"
  chmod 700 "$key_dir"
  key_file="$key_dir/secret.key"

  while true; do
    read -r -s -p "Enter LUKS passphrase: " luks_pass
    echo
    read -r -s -p "Confirm LUKS passphrase: " luks_pass_confirm
    echo
    if [[ -z $luks_pass ]]; then
      warn "Passphrase cannot be empty."
    elif [[ $luks_pass != "$luks_pass_confirm" ]]; then
      warn "Passphrases do not match. Try again."
    else
      (
        umask 077
        printf '%s' "$luks_pass" >"$key_file"
      )
      success "Temporary LUKS key prepared."
      break
    fi
  done

  if ! grep -q 'host\.disk\.luksPasswordFile' "$disko_file"; then
    sed -i "$ i\\  host.disk.luksPasswordFile = \"${key_file}\";" "$disko_file"
  fi
  if [[ $in_git == true ]]; then
    git -C "$FLAKE_ROOT" add "$disko_file"
  fi
fi

disko_rev="$(jq -r '.nodes.disko.locked.rev // empty' "$FLAKE_ROOT/flake.lock")"
disko_flake="github:nix-community/disko${disko_rev:+/$disko_rev}"

echo
echo -e "${RED}--- CRITICAL: FINAL CONFIRMATION ---${NC}"
echo -e "Target Host:  ${YELLOW}$selected_host${NC}"
echo -e "Disko Config: ${YELLOW}$disko_file${NC}"
warn "This will DESTROY all data on the configured target disk!"
read -r -p "Type 'YES' to proceed: " final_confirm
[[ $final_confirm == "YES" ]] || error "Aborted by user."

info "Running disko ($disko_flake) for $selected_host..."
sudo nix --extra-experimental-features "nix-command flakes" run "$disko_flake" -- \
  --mode destroy,format,mount --flake "$FLAKE_ROOT#$selected_host"

if grep -q 'host\.disk\.luksPasswordFile' "$disko_file"; then
  sed -i '/host\.disk\.luksPasswordFile/d' "$disko_file"
fi

hw_file="$host_dir/_hardware.nix"
write_hw=true
if [[ -f $hw_file ]]; then
  warn "$hw_file already exists and may contain custom hardware tuning."
  read -r -p "Overwrite $hw_file from /mnt? (y/N): " overwrite_hw
  [[ $overwrite_hw =~ ^[Yy]$ ]] || write_hw=false
fi

if [[ $write_hw == true ]]; then
  info "Generating hardware configuration into $hw_file..."
  nixos-generate-config --no-filesystems --show-hardware-config --root /mnt >"$hw_file"
fi

if [[ $in_git == true ]]; then
  git -C "$FLAKE_ROOT" add "$disko_file" "$hw_file"
fi

age_dest="/mnt/persistent/etc/sops/age/keys.txt"
if [[ ! -f $age_dest ]]; then
  read -r -p "Path to sops age keys.txt to install (or leave blank to copy manually later): " age_src
  if [[ -n $age_src ]]; then
    [[ -f $age_src ]] || error "Age key file not found: $age_src"
    sudo install -Dm600 "$age_src" "$age_dest"
    success "Installed sops age key to $age_dest"
  else
    warn "Remember to copy your age key to $age_dest before running 'just install'."
  fi
fi

printf '%s\n' "$selected_host" >"$LAST_DISK_HOST_FILE"
lsblk
success "Disk prep for $selected_host complete. Run 'just install' next."
