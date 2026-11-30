{ core, platform }:
let
  inherit (builtins) attrNames baseNameOf;
  grub_bios = platform.tree.nodes."system/startup/bootloader".adapters.grub_bios;
  grub_libreboot =
    platform.tree.nodes."system/startup/bootloader".adapters.grub_libreboot;
  settings = core.module_system.filling {
    type = grub_bios.settings;
    value = { };
  };
  outcome =
    start:
    grub_bios.implementation {
      node = {
        files = {
          directory = "/boot/cymenixos";
          mount_point = "/";
        };
        menu.timeout = 0;
      };
      inherit settings;
      contributions = [ ];
      dependencies.firmware = { inherit start; };
    };
in
[
  {
    name = "grub_bios depends on the platform of the firmware";
    outcome = grub_bios.dependencies.firmware.port.key;
    expectation = "system.hardware.firmware.platform";
  }
  {
    name = "grub_bios shares the settings of the menu with grub_libreboot";
    outcome = attrNames grub_bios.settings.fields;
    expectation = attrNames grub_libreboot.settings.fields;
  }
  {
    name = "grub_bios states the program that installs its boot code";
    outcome = baseNameOf (outcome "boot_sector").interface.installation;
    expectation = "grub-bios-installation";
  }
  {
    name = "grub_bios reads the menu of the root as grub_libreboot does";
    outcome = (outcome "boot_sector").interface.menu.path;
    expectation = "/boot/grub/grub.cfg";
  }
  {
    name = "a firmware that starts the configuration of grub is an error";
    outcome = map core.error.description (outcome "grub_configuration").errors;
    expectation = [
      (
        "adapter: expected a firmware that starts the boot sector, as BIOS, "
        + "found a firmware that starts the grub_configuration"
      )
    ];
  }
  {
    name = "grub_bios runs on Libreboot with SeaBIOS, which starts the boot sector";
    outcome = (outcome "boot_sector").errors or [ ];
    expectation = [ ];
  }
]
