{
  machine_run,
  packages,
  platform,
}:
let
  inherit (packages) lib;
  hybrid_system = lib.recursiveUpdate machine_run.system {
    hardware.firmware.platform.adapter = "uefi";
    startup.bootloader.adapter = "grub_efi";
    storage.pools.system.firmware.adapter = "hybrid";
  };
  machine = platform.machine {
    system = hybrid_system;
    flavors = {
      default_flavor = "console";
      console = machine_run.console_flavor;
    };
  };
  uefi_boot = {
    boot_source = "uefi";
    success_report = "cymenixos login:";
  };
in
machine_run.gate {
  name = "grub_hybrid_boot";
  inherit machine;
  boot_source = "disk";
  report_tag = "grub_hybrid_boot";
  success_report = "cymenixos login:";
  subsequent_boots = [ uefi_boot ];
}
