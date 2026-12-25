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
            "/var/lib/AccountsService"
            "/etc/NetworkManager/system-connections"
            "/var/lib/NetworkManager"
            "/var/log/journal"
            # Always keep /var/lib/sbctl so keys created on minimal survive switching to lanzaboote
            "/var/lib/sbctl"
          ]
          ++ lib.optional config.hardware.bluetooth.enable "/var/lib/bluetooth"
          ++ lib.optional config.services.smartd.enable "/var/lib/smartmontools"
          ++ lib.optional config.services.upower.enable "/var/lib/upower"
          ++ lib.optional (config.services.displayManager.noctalia-greeter.enable or false) {
            directory = "/var/lib/noctalia-greeter";
            user = "greeter";
            group = "greeter";
            mode = "0750";
          }
          ++ lib.optional config.services.tailscale.enable "/var/lib/tailscale"
          ++ lib.optionals config.virtualisation.libvirtd.enable [
            "/var/lib/libvirt"
            "/etc/libvirt"
          ]
          ++ lib.optional config.services.chrony.enable {
            directory = "/var/lib/chrony";
            user = "chrony";
            group = "chrony";
            mode = "0750";
          }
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
