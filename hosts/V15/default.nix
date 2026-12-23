{inputs, ...}: {
  flake.nixosConfigurations.V15 = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = {inherit inputs;};
    modules = [
      inputs.self.modules.nixos.V15-profile
      inputs.home-manager.nixosModules.home-manager
      ./_disko.nix
      ./_hardware.nix
      ({config, ...}: {
        networking.hostName = "V15";
        system.stateVersion = "27.05";

        host.disk.device = "/dev/nvme0n1";
        boot.resumeDevice = "/dev/pool/swap";

        users.users.${config.myConfig.user.name}.hashedPasswordFile = config.sops.secrets.user_password_V15.path;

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
