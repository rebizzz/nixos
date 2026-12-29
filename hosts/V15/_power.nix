_: {
  boot = {
    kernelModules = ["kvm-intel"];

    kernelParams = [
      "intel_iommu=on"
      "iommu=pt"

      # Override FADT ASPM-unsupported flag so PCIe links enter L1/L1SS like Windows
      "pcie_aspm=force"
      "pcie_aspm.policy=powersupersave"

      "i915.enable_guc=3"
      "i915.enable_fbc=1"
    ];

    blacklistedKernelModules = [
      "ahci"
      "xe"
      "sr_mod"
      "st"
      "mac_hid"
    ];

    extraModprobeConfig = ''
      options iwlwifi power_save=1
      options snd_hda_intel power_save=1
    '';
  };

  services = {
    thermald.enable = true;

    udev.extraRules = ''
      ACTION=="add", SUBSYSTEM=="pci", ATTR{power/control}="auto"
      ACTION=="add|change", SUBSYSTEM=="drm", KERNEL=="card[0-9]*", DRIVERS=="i915", TEST=="gt/gt0/slpc_power_profile", ATTR{gt/gt0/slpc_power_profile}="power_saving"
    '';
  };
}
