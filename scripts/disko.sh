#!/usr/bin/env bash
set -euo pipefail

FLAKE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/common.sh
source "$FLAKE_ROOT/scripts/common.sh"

LUKS_KEY_FILE="/tmp/secret.key"
TARGET_FLAKE_DIR="/mnt/home/rebiz/opt/nixos"
disko_file=""

cleanup() {
  if [[ -n $disko_file && -f $disko_file ]]; then
    sed -i '/host\.disk\.luksPasswordFile/d' "$disko_file"
  fi
  if [[ -f $LUKS_KEY_FILE ]]; then
    rm -f "$LUKS_KEY_FILE"
    info "Cleaned up temporary LUKS key."
  fi
}
trap cleanup EXIT

require_cmds nix jq lsblk nixos-generate-config rsync

selected_host="$(select_host "Select target host to partition and prepare:")"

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
  if grep -q 'host\.disk\.device' "$disko_file"; then
    sed -i "s|host\.disk\.device = \".*\";|host.disk.device = \"${new_device}\";|" "$disko_file"
  else
    sed -i "$ i\\  host.disk.device = \"${new_device}\";" "$disko_file"
  fi
fi

uses_luks=false
if grep -q "luks" "$disko_file"; then
  uses_luks=true
fi

if [[ $uses_luks == true ]]; then
  echo -e "${RED}LUKS encryption detected. Set the disk encryption passphrase:${NC}"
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
      printf '%s' "$luks_pass" >"$LUKS_KEY_FILE"
      chmod 600 "$LUKS_KEY_FILE"
      success "Temporary LUKS key prepared."
      break
    fi
  done

  if ! grep -q 'host\.disk\.luksPasswordFile' "$disko_file"; then
    sed -i "$ i\\  host.disk.luksPasswordFile = \"${LUKS_KEY_FILE}\";" "$disko_file"
  fi
fi

if command -v git &>/dev/null && git -C "$FLAKE_ROOT" rev-parse --is-inside-work-tree &>/dev/null; then
  git -C "$FLAKE_ROOT" add "$disko_file"
fi

echo
echo -e "${RED}--- CRITICAL: FINAL CONFIRMATION ---${NC}"
echo -e "Target Host:  ${YELLOW}$selected_host${NC}"
echo -e "Disko Config: ${YELLOW}$disko_file${NC}"
warn "This will DESTROY all data on the configured target disk!"
read -r -p "Type 'YES' to proceed: " final_confirm
[[ $final_confirm == "YES" ]] || error "Aborted by user."

info "Running disko for $selected_host..."
sudo nix --extra-experimental-features "nix-command flakes" run github:nix-community/disko/latest -- \
  --mode destroy,format,mount --flake "$FLAKE_ROOT#$selected_host"

sed -i '/host\.disk\.luksPasswordFile/d' "$disko_file"

info "Generating hardware configuration into $host_dir/_hardware.nix..."
nixos-generate-config --no-filesystems --root /mnt --dir "$host_dir"
mv "$host_dir/hardware-configuration.nix" "$host_dir/_hardware.nix"

if grep -q "tmpfs-" "$disko_file" && ! grep -q 'fileSystems\."/nix"\.neededForBoot' "$host_dir/_hardware.nix"; then
  sed -i '$i\  fileSystems."/nix".neededForBoot = true;\n  fileSystems."/persistent".neededForBoot = true;' "$host_dir/_hardware.nix"
fi

if command -v git &>/dev/null && git -C "$FLAKE_ROOT" rev-parse --is-inside-work-tree &>/dev/null; then
  git -C "$FLAKE_ROOT" add "$host_dir/_disko.nix" "$host_dir/_hardware.nix"
fi

info "Copying flake to $TARGET_FLAKE_DIR..."
sudo mkdir -p "$TARGET_FLAKE_DIR"
sudo rsync -a --delete --exclude='result*' --exclude='.direnv' "$FLAKE_ROOT/" "$TARGET_FLAKE_DIR/"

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

lsblk
success "Disk prep for $selected_host complete. Run 'just install' next."
