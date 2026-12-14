{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  ports.system.hardware.firmware.platform = {
    key = "system.hardware.firmware.platform";
    dependencies = { };
  };
  libreboot = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
    };
  };
  settings_value =
    value:
    filling {
      type = libreboot.settings;
      inherit value;
    };
  settings_errors =
    value:
    map (error: error.variant) (
      type.errors {
        type = libreboot.settings;
        inherit value;
      }
    );
  interface =
    value:
    (libreboot.implementation { settings = settings_value value; }).interface;
in
[
  {
    name = "libreboot belongs to the platform of the firmware";
    outcome = {
      port = libreboot.port.key;
      inherit (libreboot) name;
    };
    expectation = {
      port = "system.hardware.firmware.platform";
      name = "libreboot";
    };
  }
  {
    name = "libreboot starts grub by default, which reads the configuration of grub";
    outcome = interface { };
    expectation.start = "menu_file";
  }
  {
    name = "libreboot with seabios starts the boot sector, as a bios does";
    outcome = interface { payload = "boot_sector"; };
    expectation.start = "boot_sector";
  }
  {
    name = "libreboot with the unlocker starts the kernel of its flash";
    outcome = interface { payload = "kernel_payload"; };
    expectation.start = "kernel_payload";
  }
  {
    name = "a payload libreboot lacks is refused";
    outcome = settings_errors { payload = "tianocore"; };
    expectation = [ "type_mismatch" ];
  }
]
