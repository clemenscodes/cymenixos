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
  settings = structure "limine" { };
  implementation =
    {
      node,
      contributions,
      dependencies,
      ...
    }:
    let
      inherit (dependencies.firmware) start;
      inherit (node) files menu;
      firmware_entries = contribution.values [ "firmware_entries" ] contributions;
      errors =
        optional (!(elem start accepted_starts)) (start_error start)
        ++ map firmware_entry_error firmware_entries;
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
            disk = "${installation}/bin/limine-bios-installation";
            optical_disc = null;
            efi_system = "${trees}/efi_system";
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
