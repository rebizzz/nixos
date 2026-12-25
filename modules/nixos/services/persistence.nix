_: {
  flake.modules.nixos.persistence = {
    config,
    lib,
    ...
  }: {
    preservation = {
      enable = true;
      preserveAt."/persistent" = {
        commonMountOptions = ["x-gvfs-hide"];
        directories =
          [
            {
              directory = "/var/lib/nixos";
              inInitrd = true;
            }
            "/var/lib/systemd/timers"
            "/var/lib/systemd/backlight"
            "/var/lib/systemd/rfkill"
            "/var/lib/bluetooth"
            "/var/lib/AccountsService"
            "/var/lib/smartmontools"
            "/var/lib/upower"
            {
              directory = "/var/lib/noctalia-greeter";
              user = "greeter";
              group = "greeter";
              mode = "0750";
            }
            "/etc/NetworkManager/system-connections"
            "/var/lib/NetworkManager"
            "/var/log/journal"
            "/var/lib/tailscale"
            "/var/lib/libvirt"
            {
              directory = "/var/lib/chrony";
              user = "chrony";
              group = "chrony";
              mode = "0750";
            }
          ]
          ++ lib.optional (config.boot.lanzaboote.enable or false) "/var/lib/sbctl"
          ++ lib.optional config.virtualisation.podman.enable "/var/lib/containers";
        files = [
          {
            file = "/etc/machine-id";
            inInitrd = true;
          }
        ];
      };
    };

    services = {
      openssh.hostKeys = lib.mkIf config.services.openssh.enable [
        {
          path = "/persistent/etc/ssh/ssh_host_ed25519_key";
          type = "ed25519";
        }
        {
          path = "/persistent/etc/ssh/ssh_host_rsa_key";
          type = "rsa";
          bits = 4096;
        }
      ];

      journald = {
        settings.Journal = {
          Storage = "persistent";
          SystemMaxFiles = 5;
          SystemMaxUse = "50M";
        };
      };

      fstrim = {
        enable = true;
        interval = "weekly";
      };

      btrfs.autoScrub = {
        enable = true;
        interval = "monthly";
        fileSystems = ["/persistent"];
      };
    };

    systemd = {
      suppressedSystemUnits = ["systemd-machine-id-commit.service"];
    };
  };
}
