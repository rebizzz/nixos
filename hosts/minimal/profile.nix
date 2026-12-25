{inputs, ...}: {
  flake.modules.nixos.minimal-profile = {
    imports = with inputs.self.modules.nixos; [
      base
      boot
      power
      network
      firewall
      openssh
      tailscale
      persistence
      tools
    ];
  };
}
