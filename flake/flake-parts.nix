{inputs, ...}: {
  systems = ["x86_64-linux"];

  imports = [inputs.flake-parts.flakeModules.modules];

  perSystem = {pkgs, ...}: {
    formatter = pkgs.writeShellApplication {
      name = "fmt";
      runtimeInputs = [pkgs.alejandra];
      text = ''
        has_target=false
        skip_next=false
        end_of_opts=false
        for arg in "$@"; do
          if [ "$skip_next" = true ]; then
            skip_next=false
            continue
          fi
          if [ "$end_of_opts" = true ]; then
            has_target=true
            continue
          fi
          case "$arg" in
            --)
              end_of_opts=true
              ;;
            -e | --exclude | --experimental-config | -t | --threads)
              skip_next=true
              ;;
            -h | --help | -V | --version)
              has_target=true
              ;;
            -)
              has_target=true
              ;;
            -*) ;;
            *)
              has_target=true
              ;;
          esac
        done
        if [ "$has_target" = true ]; then
          exec alejandra "$@"
        else
          exec alejandra "$@" .
        fi
      '';
    };

    devShells = {
      default = pkgs.mkShell {
        packages = with pkgs; [
          git
          jq
          just
          nh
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
          fzf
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
          if [ -z "''${SOPS_AGE_KEY_FILE:-}" ]; then
            if [ -f /persistent/etc/sops/age/keys.txt ]; then
              export SOPS_AGE_KEY_FILE=/persistent/etc/sops/age/keys.txt
            else
              export SOPS_AGE_KEY_FILE=/etc/sops/age/keys.txt
            fi
          fi
          export PS1="\[\e[0;31m\](Secret)\$ \[\e[m\]"
        '';
      };
    };
  };
}
