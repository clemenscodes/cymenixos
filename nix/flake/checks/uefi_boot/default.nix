{
  machine_run,
  packages,
  platform,
}:
let
  inherit (packages) lib;
  uefi_system = lib.recursiveUpdate machine_run.system {
    hardware.firmware.platform.adapter = "uefi";
    startup.bootloader.adapter = "grub_efi";
    storage.pools.system.firmware.adapter = "uefi";
  };
  machine = platform.machine {
    system = uefi_system;
    flavors = {
      default_flavor = "console";
      console = machine_run.console_flavor;
    };
  };
in
machine_run.gate {
  name = "uefi_boot";
  inherit machine;
  boot_source = "uefi";
  report_tag = "uefi_boot";
  success_report = "cymenixos login:";
}
