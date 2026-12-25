{inputs, ...}: {
  flake.nixosConfigurations.minimal = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = {inherit inputs;};
    modules = [
      inputs.self.modules.nixos.minimal-profile
      ./_disko.nix
      ./_hardware.nix
      ({config, ...}: {
        networking.hostName = "minimal";
        system.stateVersion = "27.05";

        users.users.${config.myConfig.user.name}.hashedPasswordFile =
          config.sops.secrets.user_password_V15.path;
      })
    ];
  };
}
