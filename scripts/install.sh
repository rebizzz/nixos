#!/usr/bin/env bash
set -euo pipefail

FLAKE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/common.sh
source "$FLAKE_ROOT/scripts/common.sh"

LAST_DISK_HOST_FILE="/tmp/.last-disko-host"

require_cmds nix jq nixos-install nixos-enter rsync

mountpoint -q /mnt || error "/mnt is not mounted. Run 'just disko' first."

selected_host=""
if [[ -f $LAST_DISK_HOST_FILE ]]; then
  last_host="$(<"$LAST_DISK_HOST_FILE")"
  if [[ -n $last_host ]]; then
    read -r -p "Install partitioned host '$last_host'? (Y/n): " use_last
    if [[ -z $use_last || $use_last =~ ^[Yy]$ ]]; then
      selected_host="$last_host"
    fi
  fi
fi

if [[ -z $selected_host ]]; then
  selected_host="$(select_host "Select host configuration to install:" "$FLAKE_ROOT")"
fi

if [[ $(nix_eval --json "$FLAKE_ROOT#nixosConfigurations.$selected_host.config.boot.lanzaboote.enable" 2>/dev/null || echo false) == "true" ]]; then
  if ! sudo test -d /mnt/persistent/var/lib/sbctl/keys; then
    warn "Lanzaboote Secure Boot is enabled for $selected_host, but /mnt/persistent/var/lib/sbctl/keys does not exist."
    read -r -p "Create Secure Boot keys in /mnt/persistent/var/lib/sbctl now? (Y/n): " gen_sbctl
    if [[ -z $gen_sbctl || $gen_sbctl =~ ^[Yy]$ ]]; then
      require_cmds sbctl
      sudo sbctl create-keys -d /mnt/persistent/var/lib/sbctl/GUID -e /mnt/persistent/var/lib/sbctl/keys || true
      if ! sudo test -d /mnt/persistent/var/lib/sbctl/keys; then
        warn "Could not generate keys automatically; consider installing 'minimal' first and running 'sudo sbctl create-keys'."
      fi
    fi
  fi
fi

prompt_account_password() {
  local account="$1"
  local default_choice="$2"
  local prompt_hint reply retry

  if [[ $default_choice == "Y" ]]; then
    prompt_hint="(Y/n)"
  else
    prompt_hint="(y/N)"
  fi

  read -r -p "Set password for '$account' now? $prompt_hint: " reply
  if [[ -z $reply ]]; then
    [[ $default_choice == "Y" ]] || return 0
  elif [[ ! $reply =~ ^[Yy]$ ]]; then
    return 0
  fi

  until sudo nixos-enter --root /mnt -- passwd "$account"; do
    read -r -p "Password setup for '$account' failed. Retry? (Y/n): " retry
    [[ -z $retry || $retry =~ ^[Yy]$ ]] || return 0
  done
}

user_name="$(nix_eval --raw "$FLAKE_ROOT#nixosConfigurations.$selected_host.config.myConfig.user.name")"
user_home="$(nix_eval --raw "$FLAKE_ROOT#nixosConfigurations.$selected_host.config.myConfig.user.home")"
mutable_users="$(nix_eval --json "$FLAKE_ROOT#nixosConfigurations.$selected_host.config.users.mutableUsers" 2>/dev/null || echo false)"
persistence_enabled="$(nix_eval --json "$FLAKE_ROOT#nixosConfigurations.$selected_host.config.preservation.enable" 2>/dev/null || echo false)"

age_key="/mnt/persistent/etc/sops/age/keys.txt"
if ! sudo test -f "$age_key"; then
  if [[ $mutable_users == true ]]; then
    warn "sops-nix age key not found at $age_key (mutableUsers = true; continuing without sops)."
  else
    warn "sops-nix age key not found at $age_key."
    warn "Because mutableUsers = false and user password comes from sops, skipping this may lock out password login!"
    read -r -p "Continue anyway? (y/N): " confirm
    [[ $confirm =~ ^[Yy]$ ]] || error "Install aborted. Place your age key at $age_key first."
  fi
fi

info "Starting nixos-install for $selected_host..."
sudo nixos-install --no-root-passwd --flake "$FLAKE_ROOT#$selected_host"

if [[ $mutable_users == true ]]; then
  prompt_account_password "$user_name" Y
  prompt_account_password root N

  if [[ $persistence_enabled == true ]]; then
    info "Persisting user databases to /mnt/persistent/etc..."
    sudo install -d -m 0755 /mnt/persistent/etc
    for f in passwd group shadow subuid subgid; do
      [[ -e "/mnt/etc/$f" ]] || continue
      sudo cp -a "/mnt/etc/$f" "/mnt/persistent/etc/$f"
    done
  fi
fi

target_flake_dir="/mnt${user_home}/opt/nixos"

info "Copying flake to $target_flake_dir..."
sudo mkdir -p "$target_flake_dir"
sudo rsync -a --delete --exclude='result*' --exclude='.direnv' "$FLAKE_ROOT/" "$target_flake_dir/"
sudo nixos-enter --root /mnt -- chown -R "${user_name}:users" "${user_home}/opt"

rm -f "$LAST_DISK_HOST_FILE"
success "Install complete for $selected_host. Safe to reboot."
