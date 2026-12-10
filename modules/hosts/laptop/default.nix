{inputs, ...}: {
  flake.nixosConfigurations.laptop = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = {inherit inputs;};
    modules = [
      inputs.self.modules.nixos.laptop-profile
      inputs.home-manager.nixosModules.home-manager
      ./_disko.nix
      ./_hardware.nix
      ({config, ...}: {
        networking.hostName = "nixos";
        system.stateVersion = "27.05";

        host.disk.device = "/dev/nvme0n1";
        boot.resumeDevice = "/dev/pool/swap";

        users.users.${config.myConfig.user.name}.hashedPasswordFile = config.sops.secrets.user_password_laptop.path;

        home-manager = {
          extraSpecialArgs = {inherit inputs;};
          useGlobalPkgs = true;
          useUserPackages = true;
          users.${config.myConfig.user.name} = inputs.self.modules.homeManager.default;
          backupFileExtension = "bak";
        };
      })
    ];
  };
}
