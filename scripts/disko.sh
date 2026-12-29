#!/usr/bin/env bash
set -euo pipefail

FLAKE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/common.sh
source "$FLAKE_ROOT/scripts/common.sh"

usage() {
  cat <<'EOF'
Usage: disko.sh [OPTIONS]

Partition, format, and mount a host's configured disk, then generate
_hardware.nix and optionally stage the sops age key.

Options:
  --host <name>        Host to prepare (default: prompt, last prepared host)
  --device <path>      Override target block device (default: prompt/current)
  --age-key <file>     Copy sops age keys.txt to /mnt/persistent/etc/sops/age/keys.txt
  -y, --yes            Assume yes for confirmations (non-interactive defaults)
  -n, --dry-run        Validate everything and print the plan without changing disks/files
  -v, --verbose        Stream command output instead of hiding it
  -h, --help           Show this help

Warning: this DESTROYS all data on the selected disk. The host must already
exist under hosts/<name>/ (use 'just new-host' first) and /mnt must be unmounted.
EOF
}

host_arg='' device_arg='' age_src='' age_arg_set=0 selected_host=''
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
  --device)
    [[ $# -ge 2 ]] || fail "--device requires a block device path."
    device_arg="$2"; shift
    ;;
  --age-key)
    [[ $# -ge 2 ]] || fail "--age-key requires a file path."
    age_src="$2"
    age_arg_set=1; shift
    ;;
  -*) fail "Unknown option: $1" "Run 'scripts/disko.sh --help' for usage." ;;
  *) fail "Unexpected argument: $1" "Run 'scripts/disko.sh --help' for usage." ;;
  esac
  shift
done

# ---------------------------------------------------------------------------
# LUKS temporary config handling
# ---------------------------------------------------------------------------
base_backup='' luks_active=0 disko_file=''
restore_disko_base() {
  if ((luks_active == 0)); then return 0; fi
  local mode tmp
  if [[ -n $base_backup && -f $base_backup && -f $disko_file ]]; then
    mode="$(stat -c '%a' "$disko_file" 2>/dev/null || printf '644')"
    make_temp_near tmp "$disko_file"
    if cp -- "$base_backup" "$tmp" && chmod "$mode" "$tmp" && mv -f -- "$tmp" "$disko_file"; then
      cleanup_untrack "$tmp"
      info "Restored $disko_file (temporary LUKS key path removed)."
    else
      rm -f -- "$tmp"
      cleanup_untrack "$tmp"
      warn "Could not restore $disko_file; remove host.disk.luksPasswordFile manually."
    fi
  else
    warn "Missing backup of $disko_file; remove host.disk.luksPasswordFile manually."
  fi
  luks_active=0
}
disko_cleanup() { restore_disko_base; }
cleanup_register disko_cleanup

set_disko_option() {
  local file="$1" option="$2" value="$3" mode tmp
  mode="$(stat -c '%a' "$file")"
  make_temp_near tmp "$file"
  awk -v opt="$option" -v val="$value" '
    BEGIN { pat = "^[[:space:]]*host\\.disk\\." opt "[[:space:]]*=" }
    $0 ~ pat && !replaced {
      match($0, /^[[:space:]]*/)
      indent = substr($0, 1, RLENGTH)
      printf "%shost.disk.%s = \"%s\";\n", indent, opt, val
      replaced = 1
      next
    }
    {
      lines[NR] = $0
      if ($0 ~ /^[[:space:]]*}[[:space:]]*$/) last = NR
    }
    END {
      if (!replaced) {
        if (!last) last = NR + 1
        for (i = 1; i <= NR; i++) {
          if (i == last) printf "  host.disk.%s = \"%s\";\n", opt, val
          if (i in lines) print lines[i]
        }
        if (last == NR + 1) printf "  host.disk.%s = \"%s\";\n", opt, val
      } else {
        for (i = 1; i <= NR; i++) {
          if (i in lines) print lines[i]
        }
      }
    }
  ' "$file" >"$tmp"
  chmod "$mode" "$tmp"
  mv -f -- "$tmp" "$file"
  cleanup_untrack "$tmp"
}

check_disk_available() {
  local dev="$1" path type rest used=() blocked=()
  while IFS=' ' read -r path type rest; do
    [[ -n ${path:-} ]] || continue
    if [[ -n ${rest:-} ]]; then
      used+=("$path -> ${rest//\\x0a/, }")
    elif [[ $type == crypt || $type == lvm ]]; then
      blocked+=("$path ($type mapping active)")
    fi
  done < <(lsblk -nr -o PATH,TYPE,MOUNTPOINTS "$dev" 2>/dev/null || true)
  if ((${#used[@]} > 0 || ${#blocked[@]} > 0)); then
    local details=""
    local item
    for item in "${used[@]}" "${blocked[@]}"; do
      [[ -n $details ]] && details+="; "
      details+="$item"
    done
    fail "Target disk $dev is in use: $details" \
      "Unmount installer/target mounts first (sudo umount -R $MNT_ROOT) and close active mappings (sudo cryptsetup close <name>, sudo vgchange -an <vg>)." \
      "Then re-run: just disko --host $selected_host --device $dev"
  fi
}

ui_banner "NixOS disk preparation" "Declarative disko layout + host hardware config"

step 1 6 "Preflight checks"
require_cmds nix jq lsblk mountpoint nixos-generate-config stat awk
require_sudo

if [[ -n $device_arg ]]; then
  if ! msg="$(validate_block_device "$device_arg")"; then fail "$msg" "Pass a valid block device with --device."; fi
  device_arg="$(normalize_device "$device_arg")"
fi
if ((age_arg_set)); then
  if ! msg="$(validate_existing_file "$age_src")"; then fail "$msg" "Pass a readable keys.txt with --age-key."; fi
fi
if mountpoint -q "$MNT_ROOT" 2>/dev/null; then
  fail "$MNT_ROOT is already mounted." "Unmount it first: sudo umount -R $MNT_ROOT" "Then re-run 'just disko --host $([[ -n $host_arg ]] && printf '%s' "$host_arg" || printf '<host>')'."
fi

resolve_target_host selected_host "$host_arg" "Select target host to partition and prepare:" 1 "$((ASSUME_YES == 0))" "$FLAKE_ROOT" || abort "Disk preparation cancelled."

host_dir="$FLAKE_ROOT/hosts/$selected_host"
disko_file="$host_dir/_disko.nix"
[[ -f $disko_file ]] || fail "Missing $disko_file" "Create the host first with: just new-host $selected_host"

step 2 6 "Host & target disk"
host_json=''
disko_apply='c: { device = c.host.disk.device; mutable = c.myConfig.user.mutable; usesLuks = let scan = x: if !(builtins.isAttrs x) then false else (x ? type && x.type == "luks") || (x ? content && scan x.content) || (x ? partitions && builtins.any scan (builtins.attrValues x.partitions)) || (x ? lvs && builtins.any scan (builtins.attrValues x.lvs)); in builtins.any scan (builtins.attrValues (c.disko.devices.disk or {})); }'
eval_flake host_json "configuration for host $selected_host" --json \
  "$FLAKE_ROOT#nixosConfigurations.$selected_host.config" --apply "$disko_apply"
current_device="$(jq -r '.device' <<<"$host_json")"
[[ -n $current_device && $current_device != null ]] || fail "Host $selected_host does not define host.disk.device." "Ensure hosts/$selected_host/_disko.nix imports a layout from lib/disko/."
if ! msg="$(validate_device_path "$current_device")"; then fail "Invalid host.disk.device in hosts/$selected_host/_disko.nix: $msg"; fi

uses_luks="$(jq -r '.usesLuks' <<<"$host_json")"
mutable_users="$(jq -r '.mutable' <<<"$host_json")"

muted "Available disks:"
lsblk -d -o NAME,SIZE,MODEL,TYPE >&2 || true

if [[ -n $device_arg ]]; then
  target_device="$device_arg"
elif ((ASSUME_YES)); then
  if ! msg="$(validate_block_device "$current_device")"; then fail "$msg" "Pass --device /dev/... to choose a different disk."; fi
  target_device="$(normalize_device "$current_device")"
else
  ask_input target_device "Target disk device" "$current_device" validate_block_device
  target_device="$(normalize_device "$target_device")"
fi
if ! msg="$(validate_block_device "$target_device")"; then fail "$msg" "Choose an available block device with --device /dev/..."; fi
target_device="$(normalize_device "$target_device")"
check_disk_available "$target_device"
disk_desc="$(lsblk -dn -o SIZE,MODEL "$target_device" 2>/dev/null | head -n 1 || true)"
disk_desc="$(_trim "${disk_desc:-unknown size}")"

device_changed=0
if [[ $target_device != "$current_device" ]]; then
  device_changed=1
fi

step 3 6 "Encryption, keys & review"
luks_pass=''
if [[ $uses_luks == true ]] && ((DRY_RUN == 0)); then
  ask_secret luks_pass "Enter LUKS passphrase" 1
fi

hw_file="$host_dir/_hardware.nix"
write_hw=true
if [[ -f $hw_file ]]; then
  if ((ASSUME_YES)); then
    warn "Existing $hw_file will be overwritten (--yes)."
  elif ! confirm "Overwrite existing $hw_file with fresh hardware config?" N "It may contain custom hardware tuning."; then
    write_hw=false
  fi
fi

if ((age_arg_set == 0)); then
  if ((DRY_RUN == 0)) && ((ASSUME_YES == 0)); then
    ask_input age_src "Path to sops age keys.txt to install (blank = copy later)" "" validate_optional_file
  fi
fi
if [[ -n $age_src ]] && ! msg="$(validate_existing_file "$age_src")"; then
  fail "$msg" "Pass a readable keys.txt with --age-key."
fi

age_required=false
[[ $mutable_users == false ]] && age_required=true
if [[ $age_required == true && -z $age_src ]] && ((DRY_RUN == 0)); then
  warn "Host $selected_host has mutable users disabled; the sops age key is needed before 'just install'."
  if ((ASSUME_YES == 0)) && ! confirm "Continue disk prep without staging the age key now?" N "You can copy it after partitioning, before running 'just install'."; then
    abort "Disk preparation cancelled; no files or disks were changed."
  fi
fi

summary_lines=(
  "Host=$selected_host"
  "Disko config=hosts/$selected_host/_disko.nix"
  "Target disk=$target_device ($disk_desc)"
  "Encryption=$([[ $uses_luks == true ]] && printf 'LUKS (passphrase required)' || printf 'none')"
  "Age key=$([[ -n $age_src ]] && printf '%s -> %s' "$age_src" "$AGE_KEY_DEST" || printf 'not staged')"
  "Hardware=$([[ $write_hw == true ]] && { [[ -f $hw_file ]] && printf 'regenerate (overwrite)' || printf 'generate'; } || printf 'keep existing')"
)
if ((device_changed)); then
  summary_lines+=("Config edit=update host.disk.device in hosts/$selected_host/_disko.nix ($current_device -> $target_device)")
fi
ui_summary "Review" "${summary_lines[@]}"
warn "This will DESTROY all data on $target_device!"

if ((DRY_RUN)); then
  info "Dry-run complete: no disks or files were changed."
  [[ $device_changed == 1 ]] && hint "Would update host.disk.device to $target_device in hosts/$selected_host/_disko.nix"
  hint "Would run disko (destroy, format, mount) for $selected_host on $target_device"
  [[ $write_hw == true ]] && hint "Would generate hosts/$selected_host/_hardware.nix from $MNT_ROOT"
  [[ -n $age_src ]] && hint "Would install $age_src to $AGE_KEY_DEST"
  exit 0
fi

require_word "YES" "Type YES to proceed, or press Enter to cancel:" || abort "Disk preparation cancelled; no files or disks were changed."

step 4 6 "Partitioning $target_device"
if ((device_changed)); then
  set_disko_option "$disko_file" "device" "$target_device"
  info "Updated host.disk.device in hosts/$selected_host/_disko.nix"
fi
git_stage "$FLAKE_ROOT" "hosts/$selected_host/_disko.nix"

key_dir=''
if [[ $uses_luks == true ]]; then
  make_temp_dir key_dir disko-luks
  chmod 700 "$key_dir"
  key_file="$key_dir/secret.key"
  printf '%s' "$luks_pass" | atomic_write_file "$key_file" 0600
  unset luks_pass
  make_temp_file base_backup disko-backup
  cp -- "$disko_file" "$base_backup"
  luks_active=1
  set_disko_option "$disko_file" "luksPasswordFile" "$key_file"
  info "Temporary LUKS key prepared for staging."
fi

disk_tools_ready() {
  local cmd
  for cmd in sgdisk parted partprobe udevadm wipefs blkid cryptsetup pvcreate vgcreate lvcreate mkfs.btrfs btrfs mkfs.vfat mkfs.ext4 mkswap jq lsblk; do
    command -v "$cmd" >/dev/null 2>&1 || return 1
  done
}

build_disko_script() {
  local attr="$1" err_file out diag
  make_temp_file err_file
  if ! out="$("${SUDO[@]}" nix --extra-experimental-features "nix-command flakes" build --accept-flake-config --no-link --print-out-paths \
    "$FLAKE_ROOT#nixosConfigurations.$selected_host.config.system.build.$attr" </dev/null 2>"$err_file")"; then
    diag="$(cat -- "$err_file" 2>/dev/null || true)"
    rm -f -- "$err_file"
    cleanup_untrack "$err_file"
    [[ -n $diag ]] && printf '%s\n' "$diag" >&2
    fail "Failed to build $attr for $selected_host." "Run 'just check' (nix flake check --no-build) to inspect configuration errors." "Then retry: just disko --host $selected_host"
  fi
  rm -f -- "$err_file"
  cleanup_untrack "$err_file"
  printf '%s' "$out"
}

if [[ $MNT_ROOT == /mnt ]]; then
  if disk_tools_ready; then
    disko_attr="diskoScriptNoDeps"
  else
    disko_attr="diskoScript"
  fi
  info "Building $disko_attr for $selected_host..."
  disko_script="$(build_disko_script "$disko_attr")"
  run_logged "Partitioning and formatting $target_device" \
    "${SUDO[@]}" env "PATH=$PATH" "$disko_script"
else
  disko_rev="$(jq -r '.nodes.disko.locked.rev // empty' "$FLAKE_ROOT/flake.lock")"
  disko_flake="github:nix-community/disko${disko_rev:+/$disko_rev}"
  run_logged "Partitioning and formatting $target_device" \
    nix --extra-experimental-features "nix-command flakes" run "$disko_flake" -- \
    --mode destroy,format,mount --root-mountpoint "$MNT_ROOT" --flake "$FLAKE_ROOT#$selected_host"
fi

restore_disko_base
if [[ -n $key_dir && -d $key_dir ]]; then
  rm -rf -- "$key_dir"
  cleanup_untrack "$key_dir"
  key_dir=''
fi

mountpoint -q "$MNT_ROOT" || fail "Disk setup finished but $MNT_ROOT is not mounted." "Inspect with: lsblk -f && findmnt $MNT_ROOT" "Mount $MNT_ROOT manually or inspect 'just disko -v --host $selected_host --device $target_device', then run 'just install --host $selected_host'."
write_last_disko_host "$selected_host"

step 5 6 "Hardware configuration"
if [[ $write_hw == true ]]; then
  info "Generating $hw_file from $MNT_ROOT..."
  sudo_refresh
  generate_hardware_config "$hw_file" "$MNT_ROOT"
  success "Wrote hosts/$selected_host/_hardware.nix"
else
  info "Keeping existing hosts/$selected_host/_hardware.nix"
fi
git_stage "$FLAKE_ROOT" "hosts/$selected_host/_disko.nix" "hosts/$selected_host/_hardware.nix"

step 6 6 "Sops age key & handoff"
if [[ -n $age_src ]]; then
  sudo_refresh
  run_logged "Installing sops age key to $AGE_KEY_DEST" \
    "${SUDO[@]}" install -Dm600 -- "$age_src" "$AGE_KEY_DEST"
  status="$(age_key_status "$AGE_KEY_DEST")"
  if [[ $status != ok ]]; then
    fail "Installed age key at $AGE_KEY_DEST is $status (expected an AGE-SECRET-KEY-1 entry)." \
      "Verify the source file: $age_src" \
      "Replace it: sudo install -Dm600 $age_src $AGE_KEY_DEST" \
      "Then continue: just install --host $selected_host"
  fi
  success "Installed and verified sops age key at $AGE_KEY_DEST"
elif [[ $age_required == true ]]; then
  warn "No sops age key staged; $selected_host has mutable users disabled."
  hint "Before 'just install --host $selected_host', copy your key:"
  hint "sudo install -Dm600 /path/to/keys.txt $AGE_KEY_DEST"
else
  info "No sops age key staged (host uses mutable user passwords)."
fi
if [[ $write_hw == false ]]; then
  warn "_hardware.nix kept as-is; regenerate later with 'just disko' if hardware changes."
fi

ui_summary "Disk preparation complete" \
  "Host=$selected_host" \
  "Disk=$target_device ($disk_desc)" \
  "Hardware=$([[ $write_hw == true ]] && printf 'generated' || printf 'kept existing')" \
  "Age key=$([[ -n $age_src ]] && printf 'installed' || printf 'not staged')" \
  "Mounted at=$MNT_ROOT"
success "Disk prep for $selected_host complete. Next: just install --host $selected_host"
