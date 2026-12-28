{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos.linux) field_values;
  inherit (builtins)
    elem
    mapAttrs
    readFile
    substring
    toString
    ;
  inherit (cymenixos)
    adapter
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
  inherit (storage.structures) disk_location partition_location;
  archive = linux.early_archive { inherit packages process storage; };
  opaque_color = color: substring 1 6 color;
  opaque_colors = mapAttrs (_: opaque_color);
  opaque_palette =
    palette:
    let
      inherit (palette) terminal;
    in
    palette
    // {
      background = opaque_color palette.background;
      foreground = opaque_color palette.foreground;
      terminal = terminal // {
        regular_colors = opaque_colors terminal.regular_colors;
        bright_colors = opaque_colors terminal.bright_colors;
      };
    };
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
    location:
    error.mismatch.type {
      path = [ "efi_system" ];
      expectation =
        "a file system with a mount point on the partition ${location.partition} "
        + "of the pool ${location.pool}";
      finding = "none";
    };
  firmware_entry_error =
    flavor:
    error.mismatch.type {
      path = [
        "firmware_entries"
        flavor
      ];
      expectation = "a bootloader that writes an entry of the firmware";
      finding = "limine, which writes none";
    };
  volume_error =
    system_mount_point: files_mount_point:
    error.mismatch.type {
      path = [ "efi_system" ];
      expectation =
        "boot files on the EFI system partition, the volume boot() names when the firmware starts"
        + " limine";
      finding =
        "the EFI system partition at ${system_mount_point}"
        + " and the boot files at ${files_mount_point}";
    };
  measurement_error = error.mismatch.type {
    path = [ "measured_programs" ];
    expectation =
      "a bootloader that predicts the measurements of its start, so a key sealed"
      + " to them is released";
    finding = "limine, which predicts none, so nothing would be sealed";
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
  kernel_interfaces = [ "linux" ];
  realizations = [
    "bootloader"
    "boot_partitions"
  ];
  dependencies = {
    realizations.boot = type.realizations "boot" channels.boot;
    firmware = type.adapter ports.system.hardware.firmware.platform;
    themes = type.map (type.adapter ports.flavors.appearance.theme);
  };
  settings = structure "limine" {
    files = structure.field cymenixos.linux.structures.boot.files {
      default = { };
    };
    efi_system = structure.field (type.option partition_location) {
      default = null;
    };
    bios_boot = structure.field (type.option disk_location) { default = null; };
    appearance = structure.field cymenixos.appearance.structures.exception {
      default = { };
    };
  };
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
      inherit (node) menu;
      files = settings.files // {
        inherit (node.files) retention;
      };
      default_flavor = dependencies.flavors.settings.default_flavor;
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.themes.${default_flavor} or null;
        exception = settings.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      theme = theme_concern.value;
      terminal_text = optionalString (theme != null) (
        cymenixos.appearance.palette_text (opaque_palette theme.palette) (
          readFile ./foreign_code/terminal.conf
        )
      );
      firmware_entries = field_values [ "firmware_entries" ] receptions;
      system_location = settings.efi_system;
      stated_mount_point =
        if system_location == null then
          null
        else
          storage.location_mount_point {
            location = system_location;
            file_systems = field_values [ "file_systems" ] receptions;
          };
      errors =
        theme_concern.errors
        ++ optional (!(elem start accepted_starts)) (start_error start)
        ++ map firmware_entry_error firmware_entries
        ++ optional (
          field_values [ "measured_programs" ] receptions != [ ]
        ) measurement_error
        ++ optional (system_location != null && stated_mount_point == null) (
          mount_error system_location
        )
        ++ optional (
          start == "efi_application"
          && stated_mount_point != null
          && stated_mount_point != files.mount_point
        ) (volume_error stated_mount_point files.mount_point);
      menu_location = linux.boot_menu.location files.mount_point;
      early_files = field_values [ "early_files" ] receptions;
      archive_part = archive {
        inherit early_files menu_location;
        boot_directory = files.directory;
      };
      archive_line = optionalString (archive_part.writer != null) ''
        module_path: boot():${archive_part.menu_archive}
      '';
      trees = callPackage ./trees { inherit limine; };
      installation = callPackage ./installation { inherit limine; };
      bootloader_phases = {
        transition = archive_part.invocations;
        boot = archive_part.invocations;
      };
      outcome = {
        interface.realization.boot_partitions = {
          inherit (settings) efi_system bios_boot;
        };
        interface.realization.bootloader = [
          {
            menu = {
              path = menu_path files.mount_point;
              header = ''
                timeout: ${toString menu.timeout}
              ''
              + terminal_text;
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
              growths = field_values [ "growths" ] receptions;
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
                if system_location == null then
                  null
                else
                  {
                    tree = "${trees}/efi_system";
                    inherit (system_location) pool partition;
                    mount_point = stated_mount_point;
                  };
              boot_tree = "${trees}/boot";
            };
            phases = bootloader_phases;
            early_archive =
              if archive_part.writer == null then
                null
              else
                { inherit (archive_part) writer path; };
          }
        ];
      };
    in
    {
      inherit (outcome) interface;
      inherit errors;
    };
}
