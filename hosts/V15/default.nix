{inputs, ...}: {
  flake.nixosConfigurations.V15 = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = {inherit inputs;};
    modules = [
      inputs.self.modules.nixos.V15-profile
      inputs.home-manager.nixosModules.home-manager
      ./_disko.nix
      ./_hardware.nix
      ./_power.nix
      ({config, ...}: {
        networking.hostName = "V15";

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
