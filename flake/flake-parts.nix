{inputs, ...}: {
  systems = ["x86_64-linux"];

  imports = [inputs.flake-parts.flakeModules.modules];

  perSystem = {pkgs, ...}: {
    formatter = pkgs.writeShellApplication {
      name = "fmt";
      runtimeInputs = [pkgs.alejandra];
      text = ''
        if [ "$#" -eq 0 ]; then
          exec alejandra .
        else
          exec alejandra "$@"
        fi
      '';
    };

    devShells = {
      default = pkgs.mkShell {
        packages = with pkgs; [
          git
          jq
          just
          sops
          age
          ssh-to-age
          sbctl
          rsync
          alejandra
          statix
          deadnix
          shfmt
          shellcheck
        ];
      };

      secret = pkgs.mkShell {
        name = "secret";
        packages = with pkgs; [
          sops
          age
          ssh-to-age
        ];
        shellHook = ''
          export SOPS_AGE_KEY_FILE="''${SOPS_AGE_KEY_FILE:-/persistent/etc/sops/age/keys.txt}"
          export PS1="\[\e[0;31m\](Secret)\$ \[\e[m\]"
        '';
      };
    };
  };
}
