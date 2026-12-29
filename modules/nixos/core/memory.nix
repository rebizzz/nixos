_: {
  flake.modules.nixos.memory = _: {
    services.earlyoom = {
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

    zramSwap = {
      enable = true;
      algorithm = "zstd";
      memoryPercent = 50;
      priority = 100;
    };

    boot.kernel.sysctl = {
      "vm.swappiness" = 100;
      "vm.page-cluster" = 0;
      "vm.watermark_boost_factor" = 0;
      "vm.watermark_scale_factor" = 125;
      "vm.dirty_bytes" = 268435456;
      "vm.dirty_background_bytes" = 67108864;
      "vm.dirty_expire_centisecs" = 1500;
      "vm.dirty_writeback_centisecs" = 1500;
      "vm.vfs_cache_pressure" = 50;
      "vm.max_map_count" = 2147483642;
    };

    systemd.tmpfiles.rules = [
      "w /sys/module/zswap/parameters/enabled - - - - 0"
      "w /sys/kernel/mm/transparent_hugepage/enabled - - - - madvise"
      "w /sys/kernel/mm/transparent_hugepage/defrag - - - - defer+madvise"
      "w /sys/kernel/mm/transparent_hugepage/khugepaged/max_ptes_none - - - - 409"
    ];
  };
}
