{ cymenixos, ... }:
let
  inherit (cymenixos) family linux;
  menu_declaration = import ./menu {
    inherit (linux)
      boot_menu
      early_archive
      firmware_attempt
      load_option
      ;
  };
in
family {
  menu = menu_declaration { inherit cymenixos; };
  installation = import ./installation {
    inherit cymenixos;
    core_image_source = ./core_image;
  };
}
