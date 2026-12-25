_: {
  flake.modules.nixos.containers = {pkgs, ...}: {
    virtualisation.podman = {
      enable = true;
      dockerCompat = true;
      dockerSocket.enable = true;
      defaultNetwork.settings.dns_enabled = true;
      autoPrune = {
        enable = true;
        dates = "weekly";
        flags = ["-a"];
      };
    };

    networking.firewall.trustedInterfaces = ["podman+"];

    environment.systemPackages = [
      pkgs.podman-compose
      pkgs.distrobox
    ];
  };
}
