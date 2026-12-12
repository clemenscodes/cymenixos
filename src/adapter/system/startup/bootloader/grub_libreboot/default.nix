{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    error
    linux
    packages
    ports
    structure
    type
    ;
  inherit (packages.lib) optional;
  menu = linux.grub_menu { inherit cymenixos; };
  start_error =
    start:
    error.mismatch.type {
      path = [ "adapter" ];
      expectation = "a firmware that starts the grub_configuration";
      finding = "a firmware that starts the ${start}";
    };
in
adapter {
  port = ports.system.startup.bootloader;
  name = "grub_libreboot";
  receivers = [ ports.flavors.base.hierarchy ];
  dependencies.firmware = type.adapter ports.system.hardware.firmware.platform;
  settings = structure "grub_libreboot" menu.settings_fields;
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
      errors = optional (start != "grub_configuration") (start_error start);
      menu_outcome = menu.outcome {
        inherit
          node
          settings
          contributions
          dependencies
          ;
      };
      outcome = {
        interface = menu_outcome.interface // {
          installation = {
            disk = null;
            optical_disc = null;
          };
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
