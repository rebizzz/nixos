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
echo "  2. desktop (full V15 desktop stack)"
read -r -p "Choice (1-2): " profile_choice

case "$profile_choice" in
1) profile_preset="minimal" ;;
2) profile_preset="desktop" ;;
*) error "Invalid profile choice." ;;
esac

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
      ({config, ...}: {
        networking.hostName = "${host_name}";
        system.stateVersion = "27.05";

        users.users.\${config.myConfig.user.name}.hashedPasswordFile =
          config.sops.secrets.user_password_V15.path;
      })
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
        networking.hostName = "${host_name}";
        system.stateVersion = "27.05";

        users.users.\${config.myConfig.user.name}.hashedPasswordFile =
          config.sops.secrets.user_password_V15.path;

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

if mountpoint -q /mnt 2>/dev/null; then
  info "Generating hardware config from /mnt..."
  nixos-generate-config --no-filesystems --root /mnt --dir "$host_dir"
  mv "$host_dir/hardware-configuration.nix" "$host_dir/_hardware.nix"
  if [[ $layout_file == tmpfs-* ]]; then
    sed -i '$i\  fileSystems."/nix".neededForBoot = true;\n  fileSystems."/persistent".neededForBoot = true;' "$host_dir/_hardware.nix"
  fi
else
  extra_fs=""
  if [[ $layout_file == tmpfs-* ]]; then
    extra_fs=$'\n  fileSystems."/nix".neededForBoot = true;\n  fileSystems."/persistent".neededForBoot = true;'
  fi
  cat >"$host_dir/_hardware.nix" <<EOF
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

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";${extra_fs}
}
EOF
  warn "Created placeholder _hardware.nix (regenerate on target machine via 'just disko')."
fi

if command -v git &>/dev/null && git -C "$FLAKE_ROOT" rev-parse --is-inside-work-tree &>/dev/null; then
  git -C "$FLAKE_ROOT" add "$host_dir"
fi

success "Scaffolded hosts/$host_name"
info "Next: tweak hosts/$host_name/ if needed and run 'just check'."
