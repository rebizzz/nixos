_: {
  flake.modules.nixos.persistence = {
    config,
    lib,
    pkgs,
    ...
  }: let
    mutableUserFiles = ["passwd" "group" "shadow" "subuid" "subgid"];
    persistMutableUsers =
      config.preservation.enable
      && config.users.mutableUsers
      && !config.services.userborn.enable
      && !config.systemd.sysusers.enable;

    syncMutableUsers = pkgs.writeShellScript "sync-mutable-users" ''
      set -euo pipefail
      [ -d /persistent ] || exit 0
      ${pkgs.coreutils}/bin/install -d -m 0755 /persistent/etc
      for f in ${lib.escapeShellArgs mutableUserFiles}; do
        [ -e "/etc/$f" ] && [ ! -L "/etc/$f" ] || continue
        if [ -e "/persistent/etc/$f" ] && ${pkgs.diffutils}/bin/cmp -s "/etc/$f" "/persistent/etc/$f"; then
          continue
        fi
        tmp="$(${pkgs.coreutils}/bin/mktemp "/persistent/etc/.''${f}.XXXXXX")"
        ${pkgs.coreutils}/bin/cp -a "/etc/$f" "$tmp"
        ${pkgs.coreutils}/bin/mv -f "$tmp" "/persistent/etc/$f"
      done
    '';
  in {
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

    system.activationScripts = lib.mkIf persistMutableUsers {
      restoreMutableUsers = lib.stringAfter ["specialfs"] ''
        if [ "''${NIXOS_ACTION:-}" != "dry-activate" ]; then
          for f in ${lib.escapeShellArgs mutableUserFiles}; do
            if [ ! -e "/etc/$f" ] && [ -e "/persistent/etc/$f" ]; then
              ${pkgs.coreutils}/bin/cp -a "/persistent/etc/$f" "/etc/$f"
            fi
          done
        fi
      '';
      users.deps = ["restoreMutableUsers"];
      persistMutableUsers = lib.stringAfter ["users"] ''
        [ "''${NIXOS_ACTION:-}" = "dry-activate" ] || ${syncMutableUsers}
      '';
    };

    systemd = {
      suppressedSystemUnits = ["systemd-machine-id-commit.service"];

      paths.persist-mutable-users = lib.mkIf persistMutableUsers {
        wantedBy = ["multi-user.target"];
        pathConfig.PathChanged = map (f: "/etc/${f}") mutableUserFiles;
      };

      services.persist-mutable-users = lib.mkIf persistMutableUsers {
        description = "Persist mutable user databases to /persistent/etc";
        unitConfig.StartLimitIntervalSec = 0;
        serviceConfig = {
          Type = "oneshot";
          ExecStart = syncMutableUsers;
        };
      };
    };
  };
}
