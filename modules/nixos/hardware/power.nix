_: {
  flake.modules.nixos.power = _: {
    services = {
      upower.enable = true;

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
    };

    systemd.sleep.settings.Sleep = {
      HibernateMode = "platform shutdown";
      HibernateDelaySec = "30min";
    };
  };
}
