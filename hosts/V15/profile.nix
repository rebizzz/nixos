{inputs, ...}: {
  flake.modules.nixos.V15-profile = {
    imports = with inputs.self.modules.nixos; [
      base
      boot
      secureboot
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
      persistence
      tools
      brave
    ];
  };
}
