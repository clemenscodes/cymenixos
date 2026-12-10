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
  menu = linux.grub_menu { inherit cymenixos; };
  grub_installation = linux.grub_installation { inherit cymenixos; };
  start_error =
    start:
    error.mismatch.type {
      path = [ "adapter" ];
      expectation = "a firmware that starts the boot sector, as BIOS";
      finding = "a firmware that starts the ${start}";
    };
in
adapter {
  port = ports.system.startup.bootloader;
  name = "grub_bios";
  receivers = [ ports.flavors.base.hierarchy ];
  dependencies.firmware = type.adapter ports.system.hardware.firmware.platform;
  settings = structure "grub_bios" menu.settings_fields;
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
      menu_outcome = menu.outcome { inherit node settings contributions; };
      installation = grub_installation { inherit (menu_outcome) menu_search_path; };
      outcome = {
        interface = menu_outcome.interface // {
          inherit installation;
        };
        inherit (menu_outcome) contributions;
      };
    in
    if errors ++ menu_outcome.errors == [ ] then
      outcome
    else
      {
        inherit (outcome) interface;
        errors = errors ++ menu_outcome.errors;
      };
}
