_: {
  flake.modules.nixos.boot = {
    lib,
    pkgs,
    ...
  }: let
    blockedModules = [
      "esp4"
      "esp6"
      "rxrpc"
      "dccp"
      "sctp"
      "rds"
      "tipc"
      "ax25"
      "netrom"
      "rose"
      "atm"
      "cramfs"
      "freevxfs"
      "jffs2"
      "hfs"
      "hfsplus"
    ];
  in {
    boot = {
      loader = {
        systemd-boot = {
          enable = lib.mkDefault true;
          configurationLimit = 5;
          editor = false;
        };
        efi.canTouchEfiVariables = true;
        timeout = 2;
      };

      kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;
      kernelModules = ["tcp_bbr"];
      kernelParams = [
        "quiet"
        "rd.udev.log_level=3"
        "udev.log_level=0"
        "rd.systemd.show_status=auto"
      ];
      consoleLogLevel = 3;
      supportedFilesystems = ["udf" "nfs"];
      tmp.cleanOnBoot = true;

      kernel.sysctl = {
        "kernel.nmi_watchdog" = 0;
        "kernel.watchdog" = 0;
        "kernel.sysrq" = 176;
        "kernel.printk" = "3 3 3 3";

        "kernel.kptr_restrict" = 2;
        "kernel.dmesg_restrict" = 1;
        "kernel.yama.ptrace_scope" = 1;
        "fs.protected_fifos" = 2;
        "fs.protected_regular" = 2;
        "fs.file-max" = 2097152;

        "net.core.netdev_max_backlog" = 16384;
        "net.core.default_qdisc" = "fq";
        "net.ipv4.tcp_congestion_control" = "bbr";
        "net.ipv4.tcp_fastopen" = 3;
        "net.ipv4.tcp_mtu_probing" = 1;
        "net.ipv4.conf.all.accept_redirects" = 0;
        "net.ipv4.conf.default.accept_redirects" = 0;
        "net.ipv4.tcp_syncookies" = 1;
        "net.ipv4.tcp_rfc1337" = 1;
      };

      blacklistedKernelModules = blockedModules ++ ["iTCO_wdt"];
      extraModprobeConfig = lib.concatMapStringsSep "\n" (m: "install ${m} ${pkgs.coreutils}/bin/false") blockedModules;

      plymouth.enable = true;
    };

    services.udev.extraRules = ''
      ACTION=="add|change", KERNEL=="nvme[0-9]*n[0-9]*", ATTR{queue/scheduler}="none"
      ACTION=="add|change", KERNEL=="sd[a-z]*|mmcblk[0-9]*", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="mq-deadline"
      ACTION=="add|change", KERNEL=="sd[a-z]*", ATTR{queue/rotational}=="1", ATTR{queue/scheduler}="bfq"
    '';

    systemd = {
      coredump.enable = false;
      settings.Manager = {
        DefaultTimeoutStartSec = "15s";
        DefaultTimeoutStopSec = "45s";
        DefaultLimitNOFILE = "2048:2097152";
      };
      user.settings.Manager = {
        DefaultTimeoutStartSec = "15s";
        DefaultLimitNOFILE = "1024:1048576";
      };
    };
  };
}
