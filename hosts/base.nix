{inputs, ...}: {
  flake.modules.nixos.base = {
    lib,
    pkgs,
    ...
  }: {
    imports = [
      inputs.disko.nixosModules.disko
      inputs.preservation.nixosModules.default
      inputs.sops-nix.nixosModules.sops
      inputs.self.modules.nixos.nix
      inputs.self.modules.nixos.nix-ld
      inputs.self.modules.nixos.secrets
      inputs.self.modules.nixos.user
    ];

    config = {
      system.stateVersion = lib.mkDefault "27.05";

      programs.direnv = {
        enable = true;
        nix-direnv.enable = true;
        silent = true;
      };

      environment.systemPackages = [pkgs.btop];
    };
  };
}
