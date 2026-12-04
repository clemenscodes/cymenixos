{ cymenixos, ... }:
let
  ports.system.hardware.firmware.platform = {
    key = "system.hardware.firmware.platform";
    dependencies = { };
  };
  uefi = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
    };
  };
in
[
  {
    name = "a uefi belongs to the platform of the firmware and starts a program of UEFI";
    outcome = {
      port = uefi.port.key;
      inherit (uefi) name;
      inherit ((uefi.implementation { }).interface) start;
    };
    expectation = {
      port = "system.hardware.firmware.platform";
      name = "uefi";
      start = "efi_application";
    };
  }
]
