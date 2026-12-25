_: {
  flake.modules.nixos.tailscale = {
    services.tailscale = {
      enable = true;
      useRoutingFeatures = "client";
      extraDaemonFlags = ["--no-logs-no-support"];
      extraSetFlags = ["--accept-dns=false"];
    };

    networking.firewall.trustedInterfaces = ["tailscale0"];
  };
}
