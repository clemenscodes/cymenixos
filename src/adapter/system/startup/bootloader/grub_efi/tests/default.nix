{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    filter
    match
    ;
  bootloaders = cymenixos.tree.nodes."system/startup/bootloader".adapters;
  inherit (bootloaders) grub_efi grub_bios;
  settings = cymenixos.filling {
    type = grub_efi.settings;
    value = { };
  };
  outcome =
    start:
    grub_efi.implementation {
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
  inherit ((outcome "efi_application").interface) installation;
in
[
  {
    name = "grub_efi depends on the platform of the firmware";
    outcome = grub_efi.dependencies.firmware.port.key;
    expectation = "system.hardware.firmware.platform";
  }
  {
    name =
      "grub_efi shares the settings of the menu with grub_bios and adds the drivers of the "
      + "firmware the owner confirmed";
    outcome = {
      shared = filter (name: name != "firmware") (attrNames grub_efi.settings.fields);
      own = filter (name: name == "firmware") (attrNames grub_efi.settings.fields);
    };
    expectation = {
      shared = attrNames grub_bios.settings.fields;
      own = [ "firmware" ];
    };
  }
  {
    name = "grub_efi confirms no driver of the firmware unless the owner names it";
    outcome = settings.firmware.confirmed_drivers;
    expectation = [ ];
  }
  {
    name = "grub_efi fills the EFI system partition and a BIOS boot partition of a hybrid disk";
    outcome = {
      tree = match ".*-grub-efi-system-tree" installation.efi_system;
      disk = baseNameOf installation.disk;
      inherit (installation) boot_tree;
    };
    expectation = {
      tree = [ ];
      disk = "grub-bios-installation";
      boot_tree = null;
    };
  }
  {
    name = "grub_efi reads the menu of the root as every GRUB does";
    outcome = (outcome "efi_application").interface.menu.path;
    expectation = "/boot/grub/grub.cfg";
  }
  {
    name = "a firmware that starts the boot sector is an error";
    outcome = map cymenixos.error.description (outcome "boot_sector").errors;
    expectation = [
      (
        "adapter: expected a firmware that starts the efi_application, as UEFI, "
        + "found a firmware that starts the boot_sector"
      )
    ];
  }
]
