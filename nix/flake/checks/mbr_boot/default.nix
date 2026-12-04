{
  machine_run,
  packages,
  platform,
}:
let
  inherit (packages) lib;
  spare_partition = position: size: {
    inherit position size;
  };
  mbr_system = lib.recursiveUpdate machine_run.system {
    hardware.firmware.platform.adapter = "bios";
    startup.bootloader.adapter = "grub_bios";
    storage.pools.system = {
      adapter = "mbr";
      firmware.adapter = "bios";
      partitions = {
        first = spare_partition 1 "16M";
        second = spare_partition 2 "5%";
        third = spare_partition 3 "16M";
        fourth = spare_partition 4 "2.5%";
        root.position = 5;
      };
    };
  };
  machine = platform.machine {
    system = mbr_system;
    flavors = {
      default_flavor = "console";
      console = machine_run.console_flavor;
    };
  };
in
machine_run.gate {
  name = "mbr_boot";
  inherit machine;
  boot_source = "disk";
  report_tag = "mbr_boot";
  success_report = "cymenixos login:";
}
