_: {
  flake.modules.nixos.firewall = {
    config,
    lib,
    ...
  }: let
    sshService = lib.optional config.myConfig.ssh.openFirewall "ssh";
    baseZoneServices = sshService ++ ["mdns" "dhcpv6-client"];
  in {
    networking.nftables.enable = true;

    networking.firewall = {
      enable = true;
      checkReversePath = "loose";
      filterForward = true;
    };

    # Applied from Fedora Workstation's firewalld packaging (src.fedoraproject.org/rpms/firewalld):
    # - firewalld-workstation.conf: DefaultZone=FedoraWorkstation, IPv6_rpfilter=loose
    # - FedoraWorkstation.xml & fedora-only-MDNS-default.patch
    services.firewalld = {
      enable = true;
      settings = {
        DefaultZone = "FedoraWorkstation";
        NftablesCounters = true;
      };
      zones = {
        FedoraWorkstation = {
          short = "Fedora Workstation";
          description = "Unsolicited incoming network packets are rejected from port 1 to 1024, except for select network services. Incoming packets that are related to outgoing network connections are accepted. Outgoing network connections are allowed.";
          services =
            sshService
            ++ [
              "dhcpv6-client"
              "samba-client"
            ];
          ports = [
            {
              port = {
                from = 1025;
                to = 65535;
              };
              protocol = "udp";
            }
            {
              port = {
                from = 1025;
                to = 65535;
              };
              protocol = "tcp";
            }
          ];
          forward = true;
        };
        public = {
          short = "Public";
          description = "For use in public areas. You do not trust the other computers on networks to not harm your computer. Only selected incoming connections are accepted.";
          services = baseZoneServices;
          forward = true;
        };
        work = {
          short = "Work";
          description = "For use in work areas. You mostly trust the other computers on networks to not harm your computer. Only selected incoming connections are accepted.";
          services = baseZoneServices;
          forward = true;
        };
      };
    };

    # org.fedoraproject.FirewallD1.desktop.rules.choice
    security.polkit.extraConfig = ''
      polkit.addRule(function(action, subject) {
        if ((action.id == "org.fedoraproject.FirewallD1.config" ||
             action.id == "org.fedoraproject.FirewallD1.direct" ||
             action.id == "org.fedoraproject.FirewallD1.ipset" ||
             action.id == "org.fedoraproject.FirewallD1.policy" ||
             action.id == "org.fedoraproject.FirewallD1.zone") &&
            subject.active == true && subject.local == true &&
            subject.isInGroup("wheel")) {
          return polkit.Result.YES;
        }
      });
    '';
  };
}
