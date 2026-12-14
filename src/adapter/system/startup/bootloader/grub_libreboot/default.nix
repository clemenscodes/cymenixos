{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos)
    adapter
    error
    packages
    ports
    structure
    type
    ;
  inherit (packages.lib) optional;
  grub = cymenixos.tree.families."system/startup/bootloader/grub";
  inherit (grub) menu;
  start_error =
    start:
    error.mismatch.type {
      path = [ "adapter" ];
      expectation = "a firmware that starts the menu_file";
      finding = "a firmware that starts the ${start}";
    };
in
adapter {
  port = ports.system.startup.bootloader;
  name = "grub_libreboot";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "bootloader"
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
  settings = structure "grub_libreboot" menu.settings_fields;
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
      errors = optional (start != "menu_file") (start_error start);
      menu_outcome = menu.outcome {
        startup_signature = dependencies.signature or null;
        inherit
          node
          settings
          dependencies
          ;
        boot_values = receptions;
      };
      outcome = {
        interface.realization.emulation = [
          { settings.adapters.grub_libreboot.signature = null; }
        ];
        interface.realization.bootloader = [
          (
            menu_outcome.work
            // {
              installation = {
                disk = null;
                optical_disc = null;
              };
            }
          )
        ];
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
