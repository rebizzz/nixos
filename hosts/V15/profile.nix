{inputs, ...}: {
  flake.modules.nixos.V15-profile = {
    imports = with inputs.self.modules.nixos; [
      base
      boot
      memory
      secureboot
      power
      audio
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
      persistence
      tools
      brave
    ];
  };
}
