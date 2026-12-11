{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    elem
    filter
    match
    ;
  own_settings = [
    "bios_boot"
    "efi_system"
    "firmware"
  ];
  bootloaders = cymenixos.tree.nodes."system/startup/bootloader".adapters;
  inherit (bootloaders) grub_efi grub_bios;
  system_place = {
    pool = "system";
    partition = "efi";
  };
  settings_for =
    value:
    cymenixos.filling {
      type = grub_efi.settings;
      inherit value;
    };
  settings = settings_for { efi_system = system_place; };
  system_file_system = {
    mount_point = "/efi";
    root = "";
    mount_plan = "start";
    firmware_drivers = [ ];
    entries = system_place;
  };
  outcome_for =
    stated_settings: file_systems: start:
    grub_efi.implementation {
      node = {
        files = {
          directory = "/boot/cymenixos";
          mount_point = "/";
        };
        menu.timeout = 0;
      };
      settings = stated_settings;
      contributions = [ { inherit file_systems; } ];
      dependencies.firmware = { inherit start; };
    };
  outcome = outcome_for settings [ system_file_system ];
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
      shared = filter (name: !(elem name own_settings)) (
        attrNames grub_efi.settings.fields
      );
      own = filter (name: elem name own_settings) (
        attrNames grub_efi.settings.fields
      );
    };
    expectation = {
      shared = filter (name: name != "bios_boot") (
        attrNames grub_bios.settings.fields
      );
      own = own_settings;
    };
  }
  {
    name = "grub_efi confirms no driver of the firmware unless the owner names it";
    outcome = settings.firmware.confirmed_drivers;
    expectation = [ ];
  }
  {
    name =
      "grub_efi fills the EFI system partition it names, mounted where its file system states,"
      + " and no BIOS boot partition unless it names one";
    outcome = {
      tree = match ".*-grub-efi-system-tree" installation.efi_system.tree;
      inherit (installation.efi_system) pool partition mount_point;
      inherit (installation) disk boot_tree;
    };
    expectation = {
      tree = [ ];
      pool = "system";
      partition = "efi";
      mount_point = "/efi";
      disk = null;
      boot_tree = null;
    };
  }
  {
    name = "grub_efi fills the BIOS boot partition of a hybrid disk where it names one";
    outcome =
      let
        hybrid_settings = settings_for {
          efi_system = system_place;
          bios_boot = {
            pool = "system";
            partition = "bios_boot";
          };
        };
        hybrid_installation =
          (outcome_for hybrid_settings [ system_file_system ] "efi_application")
          .interface.installation;
      in
      {
        tool = baseNameOf hybrid_installation.disk.tool;
        inherit (hybrid_installation.disk) partition;
      };
    expectation = {
      tool = "grub-bios-installation";
      partition = "bios_boot";
    };
  }
  {
    name = "an EFI system partition without a mounted file system is an error at efi_system";
    outcome =
      map (error: error.path)
        (outcome_for settings [ ] "efi_application").errors;
    expectation = [ [ "efi_system" ] ];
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
