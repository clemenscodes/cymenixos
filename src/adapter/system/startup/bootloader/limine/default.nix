{ cymenixos, ... }:
let
  inherit (builtins) elem toString;
  inherit (cymenixos)
    adapter
    contribution
    error
    linux
    packages
    ports
    process
    storage
    structure
    type
    ;
  inherit (packages) callPackage limine;
  inherit (packages.lib) optional optionalString;
  inherit (storage.structures) disk_place partition_place;
  archive = linux.early_archive { inherit packages process storage; };
  accepted_starts = [
    "boot_sector"
    "efi_application"
  ];
  start_error =
    start:
    error.mismatch.type {
      path = [ "adapter" ];
      expectation = "a firmware that starts the boot_sector or an efi_application";
      finding = "a firmware that starts the ${start}";
    };
  mount_error =
    place:
    error.mismatch.type {
      path = [ "efi_system" ];
      expectation =
        "a file system with a mount point on the partition ${place.partition} "
        + "of the pool ${place.pool}";
      finding = "none";
    };
  firmware_entry_error =
    flavor:
    error.mismatch.type {
      path = [
        "firmware_entries"
        flavor
      ];
      expectation = "a bootloader that places an entry of the firmware, as grub_efi";
      finding = "limine, which places none";
    };
  menu_path =
    mount_point:
    if mount_point == "/" then
      "/limine/limine.conf"
    else
      "${mount_point}/limine/limine.conf";
in
adapter {
  port = ports.system.startup.bootloader;
  name = "limine";
  receivers = [ ports.flavors.base.hierarchy ];
  dependencies.firmware = type.adapter ports.system.hardware.firmware.platform;
  settings = structure "limine" {
    efi_system = structure.field (type.option partition_place) { default = null; };
    bios_boot = structure.field (type.option disk_place) { default = null; };
  };
  implementation =
    {
      node,
      settings,
      contributions,
      dependencies,
      ...
    }:
    let
      inherit (dependencies.firmware) start;
      inherit (node) files menu;
      firmware_entries = contribution.values [ "firmware_entries" ] contributions;
      system_place = settings.efi_system;
      stated_mount_point =
        if system_place == null then
          null
        else
          storage.place_mount_point {
            place = system_place;
            file_systems = contribution.values [ "file_systems" ] contributions;
          };
      errors =
        optional (!(elem start accepted_starts)) (start_error start)
        ++ map firmware_entry_error firmware_entries
        ++ optional (system_place != null && stated_mount_point == null) (
          mount_error system_place
        );
      menu_location = linux.boot_menu.location files.mount_point;
      early_files = contribution.values [ "early_files" ] contributions;
      archive_part = archive {
        inherit early_files menu_location;
        boot_directory = files.directory;
      };
      archive_line = optionalString (archive_part.writer != null) ''
        module_path: boot():${archive_part.menu_archive}
      '';
      trees = callPackage ./trees { inherit limine; };
      installation = callPackage ./installation { inherit limine; };
      hierarchy_contribution = contribution ports.flavors.base.hierarchy {
        steps = {
          transition = archive_part.steps;
          boot = archive_part.steps;
        };
      };
      outcome = {
        interface = {
          menu = {
            path = menu_path files.mount_point;
            header = ''
              timeout: ${toString menu.timeout}
            '';
            entry_template = ''
              /@title@
                  protocol: linux
                  path: boot():@kernel@
                  cmdline: @parameters@
                  module_path: boot():@initramfs@
            ''
            + archive_line;
          };
          files = files // {
            growths = contribution.values [ "growths" ] contributions;
          };
          formats = [ "vfat" ];
          installation = {
            disk =
              if settings.bios_boot == null then
                null
              else
                {
                  tool = "${installation}/bin/limine-bios-installation";
                  inherit (settings.bios_boot) pool partition;
                };
            optical_disc = null;
            efi_system =
              if system_place == null then
                null
              else
                {
                  tree = "${trees}/efi_system";
                  inherit (system_place) pool partition;
                  mount_point = stated_mount_point;
                };
            boot_tree = "${trees}/boot";
          };
          early_archive =
            if archive_part.writer == null then
              null
            else
              { inherit (archive_part) writer path; };
        };
        contributions = optional (archive_part.steps != [ ]) hierarchy_contribution;
      };
    in
    if errors == [ ] then
      outcome
    else
      {
        inherit (outcome) interface;
        inherit errors;
      };
}
