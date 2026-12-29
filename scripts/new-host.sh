#!/usr/bin/env bash
set -euo pipefail

FLAKE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/common.sh
source "$FLAKE_ROOT/scripts/common.sh"

usage() {
  cat <<'EOF'
Usage: new-host.sh [OPTIONS] [HOST]

Scaffold hosts/<HOST>/ with profile, disko layout, and hardware config.

Arguments:
  HOST                    New host name (letters, digits, '-' and '_')

Options:
  --profile <preset>      minimal | desktop (default: prompt, minimal)
  --layout <name>         disko layout from lib/disko/ (default: prompt)
  --disk <device>         Target block device (default: prompt)
  --mutable               Allow mutable users/passwords (no sops key needed)
  --no-mutable            Use sops-managed user password
  --from-mnt              Generate _hardware.nix from mounted /mnt without prompting
  --no-from-mnt           Skip /mnt inspection and write placeholder _hardware.nix
  -y, --yes               Assume yes for confirmations (uses safe defaults)
  -n, --dry-run           Validate and print the plan without writing files
  -v, --verbose           Stream command output instead of hiding it
  -h, --help              Show this help

Examples:
  just new-host V16
  just new-host --profile minimal --layout tmpfs-luks-btrfs --disk /dev/sda --mutable --yes vps1
EOF
}

host_name='' profile_preset='' layout_file='' disk_device='' mutable_flag='' hw_choice=''
while (($# > 0)); do
  case "$1" in
  -h | --help)
    usage; exit 0
    ;;
  -y | --yes) ASSUME_YES=1 ;;
  -n | --dry-run) DRY_RUN=1 ;;
  -v | --verbose) UI_VERBOSE=1 ;;
  --profile)
    [[ $# -ge 2 ]] || fail "--profile requires a value (minimal or desktop)."
    profile_preset="$2"; shift
    ;;
  --layout)
    [[ $# -ge 2 ]] || fail "--layout requires a value from lib/disko/."
    layout_file="$2"; shift
    ;;
  --disk | --device)
    [[ $# -ge 2 ]] || fail "--disk requires a device path."
    disk_device="$2"; shift
    ;;
  --mutable) mutable_flag=true ;;
  --no-mutable) mutable_flag=false ;;
  --from-mnt) hw_choice=yes ;;
  --no-from-mnt) hw_choice=no ;;
  -*) fail "Unknown option: $1" "Run 'scripts/new-host.sh --help' for usage." ;;
  *)
    [[ -z $host_name ]] || fail "Unexpected argument: $1" "Pass a single host name."
    host_name="$1"
    ;;
  esac
  shift
done

ui_banner "Scaffold a new host" "Creates hosts/<name>/ and stages it in git"

step 1 3 "Host details"
require_cmds lsblk
if [[ -n $host_name ]]; then
  if ! msg="$(validate_new_host_name "$host_name")"; then
    fail "$msg" "Choose another name, for example: just new-host V16"
  fi
else
  ask_input host_name "New host name (e.g. desktop, vps)" "" validate_new_host_name
fi
host_dir="$FLAKE_ROOT/hosts/$host_name"

step 2 3 "Profile, layout, and disk"
if [[ -z $profile_preset ]]; then
  ui_select profile_preset "Select profile preset:" "minimal" \
    "minimal|minimal (base, SSH, Tailscale, firewall)" \
    "desktop|desktop (full desktop stack)" || abort "Profile selection cancelled."
fi
case "$profile_preset" in
minimal | desktop) ;;
*) fail "Invalid profile preset: '$profile_preset'" "Use --profile minimal or --profile desktop." ;;
esac

mapfile -t layouts < <(find "$FLAKE_ROOT/lib/disko" -maxdepth 1 -name "*.nix" ! -name "_*" -printf '%f\n' | sort)
((${#layouts[@]} > 0)) || fail "No disko layouts found in $FLAKE_ROOT/lib/disko." "Add a layout there first."
if [[ -z $layout_file ]]; then
  local_layouts=()
  for l in "${layouts[@]}"; do local_layouts+=("$l|${l%.nix}"); done
  layout_default="tmpfs-luks-btrfs.nix"
  [[ " ${layouts[*]} " == *" $layout_default "* ]] || layout_default="${layouts[0]}"
  ui_select layout_file "Select disko layout:" "$layout_default" "${local_layouts[@]}" || abort "Layout selection cancelled."
else
  [[ $layout_file == *.nix ]] || layout_file="${layout_file}.nix"
  [[ -f "$FLAKE_ROOT/lib/disko/$layout_file" ]] || fail "Unknown disk layout: '$layout_file'" "Available layouts: ${layouts[*]}"
fi

if [[ -n $disk_device ]]; then
  if ! msg="$(validate_device_path "$disk_device")"; then fail "$msg"; fi
else
  muted "Detected block devices:"
  lsblk -d -o NAME,SIZE,MODEL,TYPE >&2 || true
  ask_input disk_device "Target disk device (e.g. /dev/nvme0n1 or /dev/sda)" "" validate_device_path
fi
disk_device="$(normalize_device "$disk_device")"
if [[ ! -b $disk_device ]]; then
  warn "$disk_device is not a block device on this machine; continuing (fine when scaffolding for remote hardware)."
fi

if [[ -z $mutable_flag ]]; then
  default_mutable=N
  [[ $profile_preset == minimal ]] && default_mutable=Y
  if ((ASSUME_YES)); then
    [[ $default_mutable == Y ]] && mutable_flag=true || mutable_flag=false
    info "Using profile default for mutable users: $mutable_flag"
  elif confirm "Allow mutable users/passwords (no sops key required)?" "$default_mutable"; then
    mutable_flag=true
  else
    mutable_flag=false
  fi
fi

use_mnt=false
if mountpoint -q "$MNT_ROOT" 2>/dev/null; then
  if [[ $hw_choice == yes ]]; then
    use_mnt=true
  elif [[ $hw_choice == no ]]; then
    use_mnt=false
  elif confirm "$MNT_ROOT is mounted. Generate _hardware.nix from it?" Y; then
    use_mnt=true
  fi
fi
if [[ $use_mnt == true ]]; then
  require_cmds nixos-generate-config
  require_sudo
fi

step 3 3 "Scaffold files"
persistence_line=''
if [[ $layout_file == tmpfs-* ]]; then persistence_line=$'      persistence\n'; fi
mutable_line=''
if [[ $mutable_flag == true ]]; then mutable_line=$'\n        myConfig.user.mutable = true;'; fi

if ((DRY_RUN)); then
  ui_summary "Dry-run plan" \
    "Host=$host_name" \
    "Profile=$profile_preset" \
    "Layout=$layout_file" \
    "Disk=$disk_device" \
    "Mutable users=$mutable_flag" \
    "Hardware=$([[ $use_mnt == true ]] && printf 'generate from %s' "$MNT_ROOT" || printf 'placeholder')"
  info "Dry-run: would create $host_dir/{_disko.nix,profile.nix,default.nix,_hardware.nix}"
  exit 0
fi

stage_dir="$(mktemp -d "$FLAKE_ROOT/hosts/.${host_name}.XXXXXX")"
track_temp "$stage_dir"

atomic_write_file "$stage_dir/_disko.nix" 0644 <<EOF
{
  imports = [../../lib/disko/${layout_file}];

  host.disk.device = "${disk_device}";
}
EOF

if [[ $profile_preset == minimal ]]; then
  atomic_write_file "$stage_dir/profile.nix" 0644 <<EOF
{inputs, ...}: {
  flake.modules.nixos.${host_name}-profile = {
    imports = with inputs.self.modules.nixos; [
      base
      boot
      power
      network
      firewall
      openssh
      tailscale
${persistence_line}      tools
    ];
  };
}
EOF
  atomic_write_file "$stage_dir/default.nix" 0644 <<EOF
{inputs, ...}: {
  flake.nixosConfigurations.${host_name} = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = {inherit inputs;};
    modules = [
      inputs.self.modules.nixos.${host_name}-profile
      ./_disko.nix
      ./_hardware.nix
      {
        networking.hostName = "${host_name}";${mutable_line}
      }
    ];
  };
}
EOF
else
  atomic_write_file "$stage_dir/profile.nix" 0644 <<EOF
{inputs, ...}: {
  flake.modules.nixos.${host_name}-profile = {
    imports = with inputs.self.modules.nixos; [
      base
      boot
      # secureboot # enable after 'sudo sbctl create-keys'
      power
      audio
      display
      gpu
      network
      firewall
      openssh
      tailscale
      system-services
      containers
      virtualisation
      desktop
      fonts
      gaming
      greeter
${persistence_line}      tools
      brave
    ];
  };
}
EOF
  atomic_write_file "$stage_dir/default.nix" 0644 <<EOF
{inputs, ...}: {
  flake.nixosConfigurations.${host_name} = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = {inherit inputs;};
    modules = [
      inputs.self.modules.nixos.${host_name}-profile
      inputs.home-manager.nixosModules.home-manager
      ./_disko.nix
      ./_hardware.nix
      ({config, ...}: {
        networking.hostName = "${host_name}";${mutable_line}

        home-manager = {
          extraSpecialArgs = {inherit inputs;};
          useGlobalPkgs = true;
          useUserPackages = true;
          users.\${config.myConfig.user.name} = inputs.self.modules.homeManager.default;
          backupFileExtension = "bak";
        };
      })
    ];
  };
}
EOF
fi

if [[ $use_mnt == true ]]; then
  info "Generating hardware configuration from $MNT_ROOT..."
  generate_hardware_config "$stage_dir/_hardware.nix" "$MNT_ROOT"
else
  atomic_write_file "$stage_dir/_hardware.nix" 0644 <<'EOF'
{
  lib,
  modulesPath,
  ...
}: {
  imports = [(modulesPath + "/installer/scan/not-detected.nix")];

  boot = {
    initrd.availableKernelModules = [
      "xhci_pci"
      "ahci"
      "nvme"
      "usb_storage"
      "sd_mod"
    ];
    kernelModules = ["kvm-intel" "kvm-amd"];
  };

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
}
EOF
  warn "Created placeholder _hardware.nix (regenerate on target via 'just disko --host $host_name')."
fi

[[ ! -e $host_dir ]] || fail "Host directory appeared while scaffolding: $host_dir" "Remove or rename it, then retry."
mv -- "$stage_dir" "$host_dir"
cleanup_untrack "$stage_dir"
git_stage "$FLAKE_ROOT" "hosts/$host_name"

ui_summary "Scaffolded host" \
  "Host=$host_name" \
  "Profile=$profile_preset" \
  "Layout=$layout_file" \
  "Disk=$disk_device" \
  "Mutable users=$mutable_flag" \
  "Path=hosts/$host_name"
success "Host '$host_name' is ready."
hint "Next: review hosts/$host_name/, run 'just check', then 'just disko --host $host_name'."
