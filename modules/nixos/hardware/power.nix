_: {
  flake.modules.nixos.power = _: {
    services = {
      thermald.enable = true;

      earlyoom = {
        enable = true;
        freeMemThreshold = 8;
        freeMemKillThreshold = 4;
        freeSwapThreshold = 70;
        freeSwapKillThreshold = 60;
        extraArgs = [
          "--prefer"
          "^(\\.Discord-wrappe|Discord|equibop|chromium|brave|\\.brave-origin-w|electron)$"
          "--avoid"
          "^(systemd|umbriel|\\.umbriel-wrappe|noctalia|\\.noctalia-wrapp|kitty|\\.kitty-wrapped|fish|pipewire|pipewire-pulse|wireplumber|easyeffects|\\.easyeffects-wr|dbus-broker|dbus-broker-lau|oo7-daemon)$"
        ];
      };

      tuned = {
        enable = true;
        ppdSupport = true;
        ppdSettings = {
          main = {
            battery_detection = true;
            default = "balanced";
          };
          profiles = {
            power-saver = "laptop-ac-powersave";
            balanced = "balanced";
            performance = "throughput-performance";
          };
          battery = {
            power-saver = "laptop-battery-powersave";
            balanced = "balanced-battery";
            performance = "throughput-performance";
          };
        };
      };

      logind.settings.Login = {
        HandleLidSwitch = "ignore";
        HandleLidSwitchExternalPower = "ignore";
        IdleAction = "ignore";
      };

      udev.extraRules = ''
        DEVPATH=="/devices/virtual/misc/cpu_dma_latency", OWNER="root", GROUP="audio", MODE="0660"
        ACTION=="add|change", KERNEL=="nvme[0-9]*n[0-9]*", ATTR{queue/scheduler}="none"
        ACTION=="add|change", KERNEL=="sd[a-z]*|mmcblk[0-9]*", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="mq-deadline"
        ACTION=="add|change", KERNEL=="sd[a-z]*", ATTR{queue/rotational}=="1", ATTR{queue/scheduler}="bfq"
      '';
    };

    zramSwap = {
      enable = true;
      algorithm = "zstd";
      memoryPercent = 50;
      priority = 100;
    };

    boot = {
      blacklistedKernelModules = ["iTCO_wdt"];

      kernel.sysctl = {
        "vm.vfs_cache_pressure" = 50;
        "vm.dirty_writeback_centisecs" = 1500;
        "vm.max_map_count" = 2147483642;
        "net.core.netdev_max_backlog" = 16384;
        "fs.file-max" = 2097152;
        "kernel.printk" = "3 3 3 3";
        "kernel.watchdog" = 0;
      };
    };

    systemd = {
      tmpfiles.rules = [
        "w /sys/module/zswap/parameters/enabled - - - - 0"
        "w /sys/kernel/mm/transparent_hugepage/enabled - - - - madvise"
        "w /sys/kernel/mm/transparent_hugepage/defrag - - - - defer+madvise"
        "w /sys/kernel/mm/transparent_hugepage/khugepaged/max_ptes_none - - - - 409"
      ];

      settings.Manager = {
        DefaultTimeoutStartSec = "15s";
        DefaultLimitNOFILE = "2048:2097152";
      };

      user.settings.Manager = {
        DefaultTimeoutStartSec = "15s";
        DefaultLimitNOFILE = "1024:1048576";
      };

      services.rtkit-daemon.serviceConfig.LogLevelMax = "info";

      sleep.settings.Sleep = {
        HibernateMode = "platform shutdown";
        HibernateDelaySec = "30min";
      };
    };
  };
}
