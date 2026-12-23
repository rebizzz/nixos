_: {
  flake.modules.nixos.persistence = _: {
    preservation = {
      enable = true;
      preserveAt."/persistent" = {
        commonMountOptions = ["x-gvfs-hide"];
        directories = [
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
        ];
        files = [
          {
            file = "/etc/machine-id";
            inInitrd = true;
          }
        ];
      };
    };

    services = {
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
