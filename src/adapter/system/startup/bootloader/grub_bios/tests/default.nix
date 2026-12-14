{ cymenixos, ... }:
let
  inherit (builtins) attrNames baseNameOf match;
  grub_bios = cymenixos.tree.nodes."system/startup/bootloader".adapters.grub_bios;
  grub_libreboot =
    cymenixos.tree.nodes."system/startup/bootloader".adapters.grub_libreboot;
  settings = cymenixos.filling {
    type = grub_bios.settings;
    value.bios_boot = {
      pool = "system";
      partition = "bios_boot";
    };
  };
  bootloader_view =
    result:
    result
    // {
      interface = builtins.head result.interface.realization.bootloader;
    };
  implementation_outcome =
    start:
    grub_bios.implementation {
      node = {
        files.retention = null;
        menu.timeout = 0;
      };
      inherit settings;
      dependencies = {
        realizations.boot = [ ];
        firmware = { inherit start; };
        flavors.settings.default_flavor = "desktop";
        themes = { };
        fonts.monospace = { };
      };
    };
  outcome = start: bootloader_view (implementation_outcome start);
  inherit ((outcome "boot_sector").interface.installation) optical_disc;
in
[
  {
    name = "grub_bios offers in the channel emulation to sign nothing";
    outcome =
      (implementation_outcome "boot_sector").interface.realization.emulation;
    expectation = [ { settings.adapters.grub_bios.signature = null; } ];
  }
  {
    name = "grub_bios depends on the platform of the firmware";
    outcome = grub_bios.dependencies.firmware.port.key;
    expectation = "system.hardware.firmware.platform";
  }
  {
    name =
      "grub_bios shares the settings of the menu with grub_libreboot and names its BIOS boot"
      + " partition";
    outcome = attrNames grub_bios.settings.fields;
    expectation = builtins.sort builtins.lessThan (
      attrNames grub_libreboot.settings.fields ++ [ "bios_boot" ]
    );
  }
  {
    name = "grub_bios states the program that installs its boot code and the partition it fills";
    outcome =
      let
        inherit ((outcome "boot_sector").interface.installation) disk;
      in
      {
        tool = baseNameOf disk.tool;
        inherit (disk) pool partition;
      };
    expectation = {
      tool = "grub-bios-installation";
      pool = "system";
      partition = "bios_boot";
    };
  }
  {
    name = "grub_bios states the image of El Torito that an optical disc starts";
    outcome = match ".*-grub-core-i386-pc-eltorito[.]img" optical_disc;
    expectation = [ ];
  }
  {
    name = "grub_bios reads the menu of the root as grub_libreboot does";
    outcome = (outcome "boot_sector").interface.menu.path;
    expectation = "/boot/grub/grub.cfg";
  }
  {
    name = "a firmware that starts the configuration of grub is an error";
    outcome = map cymenixos.error.description (outcome "menu_file").errors;
    expectation = [
      (
        "adapter: expected a firmware that starts the boot sector, "
        + "found a firmware that starts the menu_file"
      )
    ];
  }
  {
    name = "grub_bios runs on Libreboot with SeaBIOS, which starts the boot sector";
    outcome = (outcome "boot_sector").errors or [ ];
    expectation = [ ];
  }
]
