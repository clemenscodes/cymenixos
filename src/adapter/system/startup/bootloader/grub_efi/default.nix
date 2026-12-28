{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos.linux) field_values;
  inherit (cymenixos)
    adapter
    error
    ports
    structure
    type
    ;
  inherit (cymenixos.packages.lib) optional;
  inherit (cymenixos.storage.structures) disk_location partition_location;
  grub = cymenixos.tree.families."system/startup/bootloader/grub";
  inherit (grub) menu;
  grub_installation = grub.installation;
  start_error =
    start:
    error.mismatch.type {
      path = [ "adapter" ];
      expectation = "a firmware that starts the efi_application";
      finding = "a firmware that starts the ${start}";
    };
  mount_error =
    location:
    error.mismatch.type {
      path = [ "efi_system" ];
      expectation =
        "a file system with a mount point on the partition ${location.partition} "
        + "of the pool ${location.pool}";
      finding = "none";
    };
in
adapter {
  port = ports.system.startup.bootloader;
  name = "grub_efi";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "bootloader"
    "boot_partitions"
    "emulation"
  ];
  dependencies = {
    realizations.boot = type.realizations "boot" channels.boot;
    firmware = type.adapter ports.system.hardware.firmware.platform;
    signature = type.option (type.adapter ports.system.startup.signature);
    themes = type.map (type.adapter ports.flavors.appearance.theme);
    fonts.monospace = type.map (
      type.adapter ports.flavors.appearance.fonts.monospace
    );
  };
  settings = structure "grub_efi" (
    menu.settings_fields
    // {
      firmware = structure.field menu.firmware_settings { default = { }; };
      efi_system = structure.field partition_location { };
      bios_boot = structure.field (type.option disk_location) { default = null; };
    }
  );
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      receptions = cymenixos.linux.offer_values dependencies.realizations.boot;
      inherit (dependencies.firmware) start;
      system_location = settings.efi_system;
      file_systems = field_values [ "file_systems" ] receptions;
      stated_mount_point = cymenixos.storage.location_mount_point {
        location = system_location;
        inherit file_systems;
      };
      system_mount_point =
        if stated_mount_point == null then "" else stated_mount_point;
      errors =
        optional (start != "efi_application") (start_error start)
        ++ optional (stated_mount_point == null) (mount_error system_location);
      startup_signature = dependencies.signature or null;
      menu_outcome = menu.outcome {
        inherit
          node
          settings
          dependencies
          ;
        boot_values = receptions;
        efi_loader = "${installation_code.efi_system}/EFI/BOOT/BOOTX64.EFI";
        firmware_setup = true;
        inherit (settings.firmware) confirmed_drivers;
        inherit startup_signature;
        image_signing =
          if startup_signature == null then null else startup_signature.signing.image;
        efi_system_directory = system_mount_point;
        efi_enrollment = startup_signature;
      };
      menu_signature = settings.signature or null;
      installation_code = grub_installation {
        inherit (menu_outcome) menu_search_path menu_search_hint menu_search_identity;
        public_keys =
          if menu_signature == null then [ ] else menu_signature.public_keys;
        signature = startup_signature;
      };
      disk_code =
        if settings.bios_boot == null then
          null
        else
          {
            tool = installation_code.disk;
            inherit (settings.bios_boot) pool partition;
          };
      installation = {
        disk = disk_code;
        inherit (installation_code) optical_disc;
        efi_system = {
          tree = installation_code.efi_system;
          inherit (system_location) pool partition;
          mount_point = system_mount_point;
        };
        boot_tree = null;
      };
      outcome.interface.realization = {
        emulation = [ { settings.adapters.grub_efi.signature = null; } ];
        boot_partitions = {
          inherit (settings) efi_system bios_boot;
        };
        bootloader = [
          (
            menu_outcome.work
            // {
              inherit installation;
            }
          )
        ];
      };
    in
    {
      inherit (outcome) interface;
      errors = errors ++ menu_outcome.errors ++ menu_outcome.menu_search_errors;
    };
}
