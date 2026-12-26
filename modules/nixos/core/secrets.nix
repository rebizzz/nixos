_: {
  flake.modules.nixos.secrets = {
    config,
    lib,
    ...
  }: {
    sops = {
      defaultSopsFile = ../../../secrets/secrets.yaml;
      useSystemdActivation = true;
      age.keyFile = "/persistent/etc/sops/age/keys.txt";

      secrets =
        lib.optionalAttrs (!config.myConfig.user.mutable) {
          ${config.myConfig.user.passwordSecret}.neededForUsers = true;
        }
        // lib.optionalAttrs config.networking.networkmanager.enable {
          wifi_psk = {};
        }
        // lib.optionalAttrs config.services.resolved.enable {
          nextdns_profile_id = {};
        };

      templates."network-manager.env" = lib.mkIf config.networking.networkmanager.enable {
        content = ''
          WIFI_PSK=${config.sops.placeholder.wifi_psk}
        '';
      };
    };
  };
}
