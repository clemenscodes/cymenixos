{
  emulation,
  packages,
  platform,
}:
let
  inherit (packages) lib;
  bios_system = lib.recursiveUpdate emulation.system {
    hardware.firmware.platform.adapter = "bios";
    startup.bootloader.adapter = "grub_bios";
    storage.pools.system.firmware.adapter = "bios";
  };
  machine = platform.machine {
    system = bios_system;
    flavors = {
      default_flavor = "console";
      console = emulation.console_flavor;
    };
  };
in
emulation.gate {
  name = "bios_boot";
  inherit machine;
  boot_source = "disk";
  report_tag = "bios_boot";
  success_report = "cymenixos login:";
}
