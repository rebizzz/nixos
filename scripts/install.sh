#!/usr/bin/env bash
set -euo pipefail

FLAKE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/common.sh
source "$FLAKE_ROOT/scripts/common.sh"

usage() {
  cat <<'EOF'
Usage: install.sh [OPTIONS]

Install the selected host's NixOS configuration to a disk prepared by disko.sh.

Options:
  --host <name>      Host to install (default: prompt, last prepared host)
  -y, --yes          Assume yes for confirmations (still needs TTY for mutable-user passwords)
  -n, --dry-run      Validate everything and print the plan without installing
  -v, --verbose      Stream command output instead of hiding it
  -h, --help         Show this help

The target disk must already be mounted at /mnt (run 'just disko' first).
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
  -*) fail "Unknown option: $1" "Run 'scripts/install.sh --help' for usage." ;;
  *) fail "Unexpected argument: $1" "Run 'scripts/install.sh --help' for usage." ;;
  esac
  shift
done

prompt_account_password() {
  local account="$1" default="${2:-Y}" attempts=0
  while true; do
    attempts=$((attempts + 1))
    if ! confirm "Set password for '$account' now?" "$default"; then
      return 1
    fi
    sudo_refresh
    if "${SUDO[@]}" nixos-enter --root "$MNT_ROOT" -- passwd "$account"; then
      success "Password updated for '$account'."
      return 0
    fi
    warn "Password setup for '$account' failed."
    ((attempts < 3)) || return 1
    if ! confirm "Retry setting password for '$account'?" Y; then return 1; fi
  done
}

password_status() {
  local account="$1" out
  if ! out="$("${SUDO[@]}" nixos-enter --root "$MNT_ROOT" -- passwd -S "$account" 2>/dev/null)"; then
    return 1
  fi
  awk '{print $2}' <<<"$out"
}

persist_etc_file() {
  local name="$1"
  local src="$MNT_ROOT/etc/$name" dest="$MNT_ROOT/persistent/etc/$name" tmp
  [[ -e $src ]] || return 0
  if ! tmp="$("${SUDO[@]}" mktemp "${dest}.XXXXXX")"; then
    fail "Could not create temporary file for $dest." \
      "Ensure /persistent/etc is writable and enough disk space is free, then retry: just install --host $selected_host"
  fi
  if "${SUDO[@]}" cp -a -- "$src" "$tmp" && "${SUDO[@]}" mv -f -- "$tmp" "$dest"; then
    cleanup_untrack "$tmp"
    return 0
  fi
  "${SUDO[@]}" rm -f -- "$tmp" || true
  fail "Could not persist /etc/$name to /persistent/etc/$name." \
    "Retry copying: sudo cp -a $src $dest"
}

ui_banner "NixOS installer" "Install configuration and copy repo onto the prepared disk"

# ---------------------------------------------------------------------------
# 1. Preflight
# ---------------------------------------------------------------------------
step 1 6 "Preflight checks"
require_cmds nix jq lsblk mountpoint df awk stat rsync nixos-install nixos-enter
require_sudo

mountpoint -q "$MNT_ROOT" || fail "$MNT_ROOT is not mounted." \
  "Partition and mount the disk first: just disko --host <name>" \
  "Then re-run: just install --host <name>"

# ---------------------------------------------------------------------------
# 2. Select host + read its configuration
# ---------------------------------------------------------------------------
step 2 6 "Target host"
discover_hosts "$FLAKE_ROOT"
if [[ -n $host_arg ]]; then
  host_in_list "$host_arg" || fail "Host '$host_arg' not found in flake." "Available hosts: ${DISCOVERED_HOSTS[*]}"
  selected_host="$host_arg"
else
  default_host=''
  last_host="$(read_last_disko_host)"
  if [[ -n $last_host ]] && host_in_list "$last_host"; then
    default_host="$last_host"
  else
    current="$(uname -n)"
    if host_in_list "$current"; then default_host="$current"; fi
  fi
  choose_host selected_host "Select host configuration to install:" "$default_host" "$FLAKE_ROOT" || abort "Installation cancelled."
fi

# shellcheck disable=SC2016
apply_expr='c: { userName = c.myConfig.user.name; userHome = c.myConfig.user.home; mutable = c.myConfig.user.mutable; mutableUsers = c.users.mutableUsers; persistence = c.preservation.enable or false; secureBoot = c.boot.lanzaboote.enable or false; passwordSecret = c.myConfig.user.passwordSecret; hasPasswordSecret = (c.sops ? secrets) && (c.sops.secrets ? ${c.myConfig.user.passwordSecret}); sshKeyCount = builtins.length (c.myConfig.user.sshKeys or []); diskoDevice = c.host.disk.device; }'
host_json=''
eval_flake host_json "configuration for host $selected_host" --json \
  "$FLAKE_ROOT#nixosConfigurations.$selected_host.config" --apply "$apply_expr"

user_name="$(jq -r '.userName' <<<"$host_json")"
user_home="$(jq -r '.userHome' <<<"$host_json")"
mutable_users="$(jq -r '.mutableUsers' <<<"$host_json")"
persistence_enabled="$(jq -r '.persistence' <<<"$host_json")"
secure_boot="$(jq -r '.secureBoot' <<<"$host_json")"
password_secret="$(jq -r '.passwordSecret' <<<"$host_json")"
has_password_secret="$(jq -r '.hasPasswordSecret' <<<"$host_json")"
ssh_key_count="$(jq -r '.sshKeyCount' <<<"$host_json")"

[[ -n $user_name && $user_name != null ]] || fail "Host $selected_host has no myConfig.user.name." "Check hosts/$selected_host/ and modules/nixos/core/user.nix."
[[ $user_home == /* ]] || fail "Host $selected_host has an invalid myConfig.user.home: '$user_home'." "Set an absolute home path in the host config."

if [[ $mutable_users != true ]]; then
  if [[ $has_password_secret != true && ${ssh_key_count:-0} == 0 ]]; then
    fail "Host $selected_host disables mutable users but has no password secret or SSH keys." \
      "You would be locked out after boot." \
      "Set myConfig.user.passwordSecret (encrypted in secrets/secrets.yaml) or myConfig.user.sshKeys, then retry."
  fi
fi

if [[ $mutable_users == true ]] && ((UI_TTY == 0)) && ((DRY_RUN == 0)); then
  fail "Host $selected_host uses mutable user passwords, which require an interactive terminal." \
    "Re-run 'just install --host $selected_host' from an interactive terminal." \
    "Or switch the host to sops-managed login (myConfig.user.mutable = false) and an age key."
fi

age_status="$(age_key_status "$AGE_KEY_DEST")"
if [[ $age_status != ok ]]; then
  if [[ $mutable_users == true ]]; then
    warn "sops age key at $AGE_KEY_DEST is $age_status; sops secrets (Wi-Fi, DNS, etc.) stay unavailable until installed."
  else
    fail "Sops age key at $AGE_KEY_DEST is $age_status." \
      "Host $selected_host disables mutable users; without a valid age key the sops-managed password cannot decrypt and login would fail." \
      "Copy the key now: sudo install -Dm600 /path/to/keys.txt $AGE_KEY_DEST" \
      "Then re-run: just install --host $selected_host"
  fi
fi

secure_keys_present=0
if [[ $secure_boot == true ]]; then
  if root_test -d "$MNT_ROOT/persistent/var/lib/sbctl/keys"; then
    secure_keys_present=1
  elif ((DRY_RUN)); then
    warn "Secure Boot keys missing at $MNT_ROOT/persistent/var/lib/sbctl/keys (would offer to create them)."
  else
    warn "Lanzaboote Secure Boot is enabled for $selected_host, but sbctl keys are missing."
    if confirm "Create Secure Boot keys in $MNT_ROOT/persistent/var/lib/sbctl now?" Y; then
      require_cmds sbctl
      sudo_refresh
      "${SUDO[@]}" mkdir -p -- "$MNT_ROOT/persistent/var/lib/sbctl"
      run_logged "Creating Secure Boot keys" \
        "${SUDO[@]}" sbctl create-keys -d "$MNT_ROOT/persistent/var/lib/sbctl/GUID" -e "$MNT_ROOT/persistent/var/lib/sbctl/keys"
      root_test -d "$MNT_ROOT/persistent/var/lib/sbctl/keys" || fail "Secure Boot keys were not created." \
        "Inspect the log above, then retry: just install --host $selected_host" \
        "Alternative: install the 'minimal' host first, run 'sudo sbctl create-keys' on it, then switch to $selected_host."
      secure_keys_present=1
    else
      fail "Cannot continue Secure Boot host $selected_host without sbctl keys." \
        "Either allow key creation on the next run, or copy existing keys to $MNT_ROOT/persistent/var/lib/sbctl."
    fi
  fi
fi

space_path="$MNT_ROOT/nix"
[[ -d $space_path ]] || space_path="$MNT_ROOT"
avail_kb="$(df -Pk "$space_path" 2>/dev/null | awk 'NR == 2 {print $4}')"
if [[ $avail_kb =~ ^[0-9]+$ ]]; then
  if ((avail_kb < 2 * 1024 * 1024)); then
    fail "Only $((avail_kb / 1024)) MiB free on $space_path." \
      "NixOS needs at least ~2 GiB; free space or use a larger disk, then re-run 'just disko' and 'just install'."
  elif ((avail_kb < 8 * 1024 * 1024)); then
    warn "Only $((avail_kb / 1024)) MiB free on $space_path; a desktop install may run out of space."
  fi
fi

target_flake_dir="$MNT_ROOT${user_home}/opt/nixos"
if [[ $secure_boot == true && $secure_keys_present == 0 ]]; then
  secure_summary="enabled (keys missing; dry-run)"
elif [[ $secure_boot == true ]]; then
  secure_summary="enabled (keys ready)"
else
  secure_summary="disabled"
fi
ui_summary "Install review" \
  "Host=$selected_host" \
  "Flake=$FLAKE_ROOT" \
  "Install root=$MNT_ROOT" \
  "User=$user_name ($user_home)" \
  "Mutable users=$mutable_users" \
  "Password secret=$([[ $mutable_users == true ]] && printf 'not used (mutable)' || printf '%s (sops)' "$password_secret")" \
  "Sops age key=$age_status" \
  "Secure Boot=$secure_summary" \
  "Persist mutable users=$persistence_enabled" \
  "Repo copy=$target_flake_dir (overwrites existing)"

if ((DRY_RUN)); then
  info "Dry-run complete: no changes made."
  hint "Would run: ${SUDO[*]:-} nixos-install --no-root-passwd --flake $FLAKE_ROOT#$selected_host"
  [[ $mutable_users == true ]] && hint "Would prompt for user/root passwords after install"
  hint "Would copy repo to $target_flake_dir"
  exit 0
fi

require_word "YES" "Type YES to install $selected_host to $MNT_ROOT, or press Enter to cancel:" || abort "Installation cancelled; nothing was installed."

# ---------------------------------------------------------------------------
# 3-4. Install
# ---------------------------------------------------------------------------
step 3 6 "Installing NixOS"
sudo_refresh
run_logged "nixos-install for $selected_host" \
  "${SUDO[@]}" nixos-install --no-root-passwd --flake "$FLAKE_ROOT#$selected_host"
root_test -e "$MNT_ROOT/nix/var/nix/profiles/system" || fail "nixos-install finished but the system profile is missing under $MNT_ROOT/nix." \
  "Inspect the install output above, then retry: just install --host $selected_host"

step 4 6 "Accounts & persistence"
root_password_set=false
if [[ $mutable_users == true ]]; then
  sudo_refresh
  if ! prompt_account_password "$user_name" Y; then
    warn "No password was set for '$user_name'."
    if ! confirm "Continue without a password for '$user_name'?" N "You will not be able to log in as $user_name until a password is set."; then
      prompt_account_password "$user_name" Y || fail "No password set for $user_name; refusing to finish and lock you out." \
        "Set it now: sudo nixos-enter --root $MNT_ROOT -- passwd $user_name" \
        "Then finish the remaining steps: just install --host $selected_host"
    fi
  fi
  status="$(password_status "$user_name" || true)"
  if [[ $status != P ]]; then
    warn "Password status for '$user_name' is '${status:-unknown}' (expected usable password 'P')."
    if ! confirm "Continue anyway without a usable password for '$user_name'?" N "You will need console/SSH-key access or recovery mode to set one."; then
      fail "Install paused: user password not usable." \
        "Set it now: sudo nixos-enter --root $MNT_ROOT -- passwd $user_name" \
        "Then re-run: just install --host $selected_host"
    fi
  else
    success "Verified login password is set for '$user_name'."
  fi
  if prompt_account_password root N; then root_password_set=true; fi
  if [[ $persistence_enabled == true ]]; then
    info "Persisting mutable user databases to $MNT_ROOT/persistent/etc..."
    sudo_refresh
    "${SUDO[@]}" install -d -m 0755 "$MNT_ROOT/persistent/etc"
    for f in passwd group shadow subuid subgid; do
      persist_etc_file "$f"
    done
    success "Persisted user databases across tmpfs root."
  fi
else
  info "Host uses sops-managed password; skipping interactive passwd prompts."
  if [[ $age_status == ok ]]; then
    success "Sops age key present and looks valid at $AGE_KEY_DEST."
  fi
  if [[ $persistence_enabled == true ]]; then
    info "Mutable users disabled; no /etc/passwd persistence needed."
  fi
fi

step 5 6 "Copy repository to target"
sudo_refresh
"${SUDO[@]}" mkdir -p -- "$target_flake_dir"
run_logged "Copying flake to $target_flake_dir" \
  "${SUDO[@]}" rsync -a --delete --exclude='result*' --exclude='.direnv' -- "$FLAKE_ROOT/" "$target_flake_dir/"
run_logged "Fixing ownership of ${user_home}/opt" \
  "${SUDO[@]}" nixos-enter --root "$MNT_ROOT" -- chown -R "${user_name}:users" "${user_home}/opt"
clear_last_disko_host

step 6 6 "Finish"
ui_summary "Install complete" \
  "Host=$selected_host" \
  "User=$user_name ($user_home)" \
  "Mutable users=$mutable_users" \
  "Root password=$([[ $root_password_set == true ]] && printf 'set' || printf 'unchanged/locked')" \
  "Secure Boot=$secure_summary" \
  "Repo=$target_flake_dir"
success "Install complete for $selected_host. Safe to reboot."
hint "Next: sudo reboot"
if [[ $secure_boot == true ]] && [[ $secure_keys_present == 1 ]]; then
  hint "After boot, enroll Secure Boot keys if not done yet: sudo sbctl enroll-keys --microsoft"
fi
