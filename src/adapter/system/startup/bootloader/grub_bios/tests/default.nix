{ cymenixos, ... }:
let
  inherit (builtins) attrNames baseNameOf match;
  grub_bios = cymenixos.tree.nodes."system/startup/bootloader".adapters.grub_bios;
  grub_libreboot =
    cymenixos.tree.nodes."system/startup/bootloader".adapters.grub_libreboot;
  settings = cymenixos.filling {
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
  inherit ((outcome "boot_sector").interface.installation) optical_disc;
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
    outcome = baseNameOf (outcome "boot_sector").interface.installation.disk;
    expectation = "grub-bios-installation";
  }
  {
    name = "grub_bios states the image of El Torito that an optical disc starts";
    outcome = match ".*-grub-bios-core-i386-pc-eltorito[.]img" optical_disc;
    expectation = [ ];
  }
  {
    name = "grub_bios reads the menu of the root as grub_libreboot does";
    outcome = (outcome "boot_sector").interface.menu.path;
    expectation = "/boot/grub/grub.cfg";
  }
  {
    name = "a firmware that starts the configuration of grub is an error";
    outcome = map cymenixos.error.description (outcome "grub_configuration").errors;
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
