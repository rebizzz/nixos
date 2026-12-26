#!/usr/bin/env bash
set -euo pipefail

FLAKE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/common.sh
source "$FLAKE_ROOT/scripts/common.sh"

require_cmds lsblk nixos-generate-config

host_name="${1:-}"
if [[ -z $host_name ]]; then
  read -r -p "New host name (e.g. desktop, vps): " host_name
fi
[[ $host_name =~ ^[a-zA-Z0-9_-]+$ ]] || error "Invalid host name: '$host_name'"

host_dir="$FLAKE_ROOT/hosts/$host_name"
[[ -e $host_dir ]] && error "Host directory already exists: $host_dir"

echo -e "${BLUE}Select profile preset:${NC}"
echo "  1. minimal (base, SSH, Tailscale, firewall)"
echo "  2. desktop (full desktop stack)"
read -r -p "Choice (1-2): " profile_choice

case "$profile_choice" in
1) profile_preset="minimal" ;;
2) profile_preset="desktop" ;;
*) error "Invalid profile choice." ;;
esac

read -r -p "Allow mutable users/passwords (no sops key required)? (y/N): " mutable_choice
mutable_block=""
if [[ $mutable_choice =~ ^[Yy]$ ]]; then
  mutable_block="
        myConfig.user.mutable = true;"
fi

mapfile -t layouts < <(find "$FLAKE_ROOT/lib/disko" -maxdepth 1 -name "*.nix" ! -name "_*" -printf "%f\n" | sort)
((${#layouts[@]} > 0)) || error "No disko layouts found in $FLAKE_ROOT/lib/disko"

echo -e "${BLUE}Select disko layout:${NC}"
for i in "${!layouts[@]}"; do
  echo "  $((i + 1)). ${layouts[$i]}"
done
read -r -p "Choice (number): " layout_choice
if [[ ! $layout_choice =~ ^[0-9]+$ ]] || ((layout_choice < 1 || layout_choice > ${#layouts[@]})); then
  error "Invalid layout choice."
fi
layout_file="${layouts[$((layout_choice - 1))]}"

echo
lsblk -d -o NAME,SIZE,MODEL,TYPE
echo
read -r -p "Target disk device (e.g. /dev/nvme0n1 or /dev/sda): " disk_device
[[ -n $disk_device ]] || error "Disk device cannot be empty."
[[ $disk_device == /* ]] || disk_device="/dev/$disk_device"

mkdir -p "$host_dir"

cat >"$host_dir/_disko.nix" <<EOF
{
  imports = [../../lib/disko/${layout_file}];

  host.disk.device = "${disk_device}";
}
EOF

persistence_module=""
if [[ $layout_file == tmpfs-* ]]; then
  persistence_module="      persistence"
fi

if [[ $profile_preset == "minimal" ]]; then
  cat >"$host_dir/profile.nix" <<EOF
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
${persistence_module:+${persistence_module}
}      tools
    ];
  };
}
EOF
  cat >"$host_dir/default.nix" <<EOF
{inputs, ...}: {
  flake.nixosConfigurations.${host_name} = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = {inherit inputs;};
    modules = [
      inputs.self.modules.nixos.${host_name}-profile
      ./_disko.nix
      ./_hardware.nix
      {
        networking.hostName = "${host_name}";${mutable_block}
      }
    ];
  };
}
EOF
else
  cat >"$host_dir/profile.nix" <<EOF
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
${persistence_module:+${persistence_module}
}      tools
      brave
    ];
  };
}
EOF
  cat >"$host_dir/default.nix" <<EOF
{inputs, ...}: {
  flake.nixosConfigurations.${host_name} = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = {inherit inputs;};
    modules = [
      inputs.self.modules.nixos.${host_name}-profile
      inputs.home-manager.nixosModules.home-manager
      ./_disko.nix
      ./_hardware.nix
      ({config, ...}: {
        networking.hostName = "${host_name}";${mutable_block}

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

use_mnt=false
if mountpoint -q /mnt 2>/dev/null; then
  read -r -p "/mnt is mounted. Generate _hardware.nix from /mnt? (Y/n): " gen_mnt
  if [[ -z $gen_mnt || $gen_mnt =~ ^[Yy]$ ]]; then
    use_mnt=true
  fi
fi

if [[ $use_mnt == true ]]; then
  info "Generating hardware config from /mnt..."
  generate_hardware_config "$host_dir/_hardware.nix" /mnt
else
  cat >"$host_dir/_hardware.nix" <<'EOF'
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
  warn "Created placeholder _hardware.nix (regenerate on target machine via 'just disko')."
fi

if command -v git &>/dev/null && git -C "$FLAKE_ROOT" rev-parse --is-inside-work-tree &>/dev/null; then
  git -C "$FLAKE_ROOT" add "$host_dir"
fi

success "Scaffolded hosts/$host_name"
info "Next: tweak hosts/$host_name/ if needed and run 'just check'."
