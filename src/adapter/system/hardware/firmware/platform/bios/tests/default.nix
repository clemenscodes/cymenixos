{ cymenixos, ... }:
let
  ports.system.hardware.firmware.platform = {
    key = "system.hardware.firmware.platform";
    dependencies = { };
  };
  bios = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
    };
  };
in
[
  {
    name = "a bios belongs to the platform of the firmware and starts the boot sector";
    outcome = {
      port = bios.port.key;
      inherit (bios) name;
      inherit ((bios.implementation { }).interface) start;
    };
    expectation = {
      port = "system.hardware.firmware.platform";
      name = "bios";
      start = "boot_sector";
    };
  }
]
