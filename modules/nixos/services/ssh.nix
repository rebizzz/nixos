_: {
  flake.modules.nixos.openssh = {
    config,
    lib,
    ...
  }: {
    options.myConfig.ssh.openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether to expose SSH (port 22) in the public firewall; otherwise SSH is only accessible via trusted interfaces such as Tailscale.";
    };

    config = {
      services.openssh = {
        enable = true;
        openFirewall = config.myConfig.ssh.openFirewall;
        settings = {
          PasswordAuthentication = false;
          PermitRootLogin = "no";
          KbdInteractiveAuthentication = false;
        };
      };
    };
  };
}
