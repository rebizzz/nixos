_: {
  flake.modules.nixos.network = {config, ...}: {
    networking = {
      networkmanager = {
        enable = true;
        dns = "systemd-resolved";
        # still per-SSID random, just not re-rolled on every connect — that churned
        # DHCP and flushed the resolved cache each reconnect.
        wifi.macAddress = "stable";
        wifi.powersave = true;
        unmanaged = ["interface-name:tailscale*"];
        settings.connectivity.enabled = false;

        ensureProfiles = {
          environmentFiles = [config.sops.templates."network-manager.env".path];
          profiles.ReBiz = {
            connection = {
              id = "ReBiz";
              type = "wifi";
              autoconnect = true;
              zone = "FedoraWorkstation";
            };
            wifi = {
              mode = "infrastructure";
              ssid = "ReBiz";
            };
            wifi-security = {
              key-mgmt = "sae";
              psk = "$WIFI_PSK";
            };
            ipv4 = {
              method = "auto";
              ignore-auto-dns = true;
              dhcp-ipv6-only-preferred = 1; # RFC 8925 IPv6-mostly support (Fedora 45 default)
            };
            ipv6 = {
              addr-gen-mode = "stable-privacy";
              method = "auto";
              ignore-auto-dns = true;
            };
          };
        };
      };
    };

    sops.templates."resolved-nextdns.conf" = {
      content = let
        id = config.sops.placeholder.nextdns_profile_id;
        label = "NixOS-${id}";
      in ''
        [Resolve]
        DNS=45.90.28.0#${label}.dns.nextdns.io 2a07:a8c0::#${label}.dns.nextdns.io 45.90.30.0#${label}.dns.nextdns.io 2a07:a8c1::#${label}.dns.nextdns.io
        Domains=~.
      '';
      mode = "0440";
      group = "systemd-resolve";
      restartUnits = ["systemd-resolved.service"];
    };

    systemd.tmpfiles.rules = [
      "d /etc/systemd/resolved.conf.d 0755 root root -"
      "L+ /etc/systemd/resolved.conf.d/nextdns.conf - - - - ${config.sops.templates."resolved-nextdns.conf".path}"
    ];

    systemd.services.systemd-resolved = {
      wants = ["sops-install-secrets.service" "systemd-tmpfiles-setup.service"];
      after = ["sops-install-secrets.service" "systemd-tmpfiles-setup.service"];
    };

    services = {
      resolved = {
        enable = true;
        settings.Resolve = {
          FallbackDNS = [
            "1.1.1.1#one.one.one.one"
            "1.0.0.1#one.one.one.one"
            "2606:4700:4700::1111#one.one.one.one"
            "2606:4700:4700::1001#one.one.one.one"
          ];
          DNSSEC = "no";
          Domains = "~.";
          DNSOverTLS = "opportunistic";
          StaleRetentionSec = "4h";
          LLMNR = "no";
          MulticastDNS = "no";
        };
      };

      chrony.enable = true;

      avahi = {
        enable = true;
        nssmdns4 = true;
      };
    };
  };
}
