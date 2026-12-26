{inputs, ...}: {
  flake.nixosConfigurations.minimal = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = {inherit inputs;};
    modules = [
      inputs.self.modules.nixos.minimal-profile
      ./_disko.nix
      ./_hardware.nix
      {
        networking.hostName = "minimal";
        myConfig.user.mutable = true;
      }
    ];
  };
}
