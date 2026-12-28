{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos)
    adapter
    error
    ports
    structure
    type
    ;
  inherit (cymenixos.packages.lib) optional;
  inherit (cymenixos.storage.structures) disk_location;
  grub = cymenixos.tree.families."system/startup/bootloader/grub";
  inherit (grub) menu;
  grub_installation = grub.installation;
  start_error =
    start:
    error.mismatch.type {
      path = [ "adapter" ];
      expectation = "a firmware that starts the boot sector";
      finding = "a firmware that starts the ${start}";
    };
in
adapter {
  port = ports.system.startup.bootloader;
  name = "grub_bios";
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
  settings = structure "grub_bios" (
    menu.settings_fields
    // {
      bios_boot = structure.field disk_location { };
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
      errors = optional (start != "boot_sector") (start_error start);
      menu_outcome = menu.outcome {
        startup_signature = dependencies.signature or null;
        inherit
          node
          settings
          dependencies
          ;
        boot_values = receptions;
      };
      installation_code = grub_installation {
        inherit (menu_outcome) menu_search_path menu_search_hint menu_search_identity;
      };
      installation = {
        disk = {
          tool = installation_code.disk;
          inherit (settings.bios_boot) pool partition;
        };
        inherit (installation_code) optical_disc;
        efi_system = null;
        boot_tree = null;
      };
      outcome.interface.realization = {
        emulation = [
          { settings.adapters.grub_bios.signature = null; }
        ];
        boot_partitions = {
          inherit (settings) bios_boot;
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
