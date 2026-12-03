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
  inherit (packages) callPackage grub2;
  inherit (packages.lib) optional;
  menu = linux.grub_menu { inherit cymenixos; };
  boot_image = "${grub2}/lib/grub/i386-pc/boot.img";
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
      inherit (menu_outcome) menu_search_path;
      core_image = callPackage ./core_image {
        inherit menu_search_path;
        format = "i386-pc";
      };
      optical_disc_image = callPackage ./core_image {
        inherit menu_search_path;
        format = "i386-pc-eltorito";
      };
      installation = callPackage ./installation {
        inherit boot_image core_image;
      };
      outcome = {
        interface = menu_outcome.interface // {
          installation = {
            disk = "${installation}/bin/grub-bios-installation";
            optical_disc = "${optical_disc_image}";
          };
        };
        inherit (menu_outcome) contributions;
      };
    in
    if errors == [ ] then outcome else { inherit errors; };
}
