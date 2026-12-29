{inputs, ...}: {
  flake.modules.nixos.minimal-profile = {
    imports = with inputs.self.modules.nixos; [
      base
      boot
      memory
      network
      firewall
      openssh
      tailscale
      persistence
      tools
    ];
  };
}
