{
  machine_run,
  packages,
  platform,
}:
let
  inherit (packages) lib;
  bios_system = lib.recursiveUpdate machine_run.system {
    hardware.firmware.platform.adapter = "bios";
    startup.bootloader.adapter = "grub_bios";
    storage.pools.system.partitions = {
      boot_code = {
        position = 1;
        size = "1M";
        purpose = "boot_code";
      };
      root.position = 2;
    };
  };
  machine = platform.machine {
    system = bios_system;
    flavors = {
      default_flavor = "console";
      console = machine_run.console_flavor;
    };
  };
in
machine_run.gate {
  name = "bios_boot";
  inherit machine;
  boot_source = "disk";
  report_tag = "BIOS_BOOT";
  success_report = "cymenixos login:";
  success_commands = ''
    echo "[BIOS_BOOT] the BIOS of QEMU started GRUB from the disk, and" \
      "the machine reached the login prompt."
  '';
}
