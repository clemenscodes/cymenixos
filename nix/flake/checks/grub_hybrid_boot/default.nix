{
  emulation,
  packages,
  platform,
}:
let
  inherit (packages) lib;
  hybrid_system = lib.recursiveUpdate emulation.system {
    hardware.firmware.platform.adapter = "uefi";
    startup.bootloader.adapter = "grub_efi";
    storage.pools.system.firmware.adapter = "hybrid";
  };
  machine = platform.machine {
    system = hybrid_system;
    flavors = {
      default_flavor = "console";
      console = emulation.console_flavor;
    };
  };
  uefi_boot = {
    boot_source = "uefi";
    success_report = "cymenixos login:";
  };
in
emulation.gate {
  name = "grub_hybrid_boot";
  inherit machine;
  boot_source = "disk";
  report_tag = "grub_hybrid_boot";
  success_report = "cymenixos login:";
  subsequent_boots = [ uefi_boot ];
}
