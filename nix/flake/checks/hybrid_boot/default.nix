{
  emulation,
  packages,
  platform,
}:
let
  inherit (packages) lib;
  hybrid_system = lib.recursiveUpdate emulation.system {
    hardware.firmware.platform.adapter = "bios";
    startup.bootloader = {
      adapter = "limine";
      files = {
        directory = "/boot/cymenixos";
        mount_point = "/boot";
      };
    };
    storage.pools.system = {
      firmware.adapter = "hybrid";
      partitions = {
        boot = {
          position = 1;
          size = "160M";
          filesystem = {
            adapter = "vfat";
            mount_point = "/boot";
          };
        };
        root.position = 2;
      };
    };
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
  name = "hybrid_boot";
  inherit machine;
  boot_source = "disk";
  report_tag = "hybrid_boot";
  success_report = "cymenixos login:";
  subsequent_boots = [ uefi_boot ];
}
