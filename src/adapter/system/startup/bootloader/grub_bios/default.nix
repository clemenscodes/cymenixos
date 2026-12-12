{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    error
    linux
    ports
    structure
    type
    ;
  inherit (cymenixos.packages.lib) optional;
  inherit (cymenixos.storage.structures) disk_place;
  menu = linux.grub_menu { inherit cymenixos; };
  grub_installation = linux.grub_installation { inherit cymenixos; };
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
  receivers = [ ports.flavors.base.hierarchy ];
  dependencies.firmware = type.adapter ports.system.hardware.firmware.platform;
  settings = structure "grub_bios" (
    menu.settings_fields
    // {
      bios_boot = structure.field disk_place { };
    }
  );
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
      errors = optional (start != "boot_sector") (start_error start);
      menu_outcome = menu.outcome {
        inherit
          node
          settings
          contributions
          dependencies
          ;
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
      outcome = {
        interface = menu_outcome.interface // {
          inherit installation;
        };
        inherit (menu_outcome) contributions;
      };
    in
    if errors ++ menu_outcome.errors ++ menu_outcome.menu_search_errors == [ ] then
      outcome
    else
      {
        inherit (outcome) interface;
        errors = errors ++ menu_outcome.errors ++ menu_outcome.menu_search_errors;
      };
}
