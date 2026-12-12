{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos.packages) lib mesa;
  inherit (lib) optional;
  inherit (cymenixos)
    adapter
    contribution
    ports
    structure
    type
    ;
  inherit (structure) field list_field;
  i686 = structure "mesa i686" {
    drivers = list_field type.derivation;
  };
  library_directory = driver: "${driver}/lib";
in
adapter {
  port = ports.flavors.hardware.graphics;
  name = "mesa";
  receivers = [
    ports.flavors.base.hierarchy
    ports.flavors.startup.initramfs
  ];
  settings = structure "mesa" {
    package = field type.derivation { default = mesa; };
    drivers = list_field type.derivation;
    i686 = field i686 { default = { }; };
    kernel_driver = field (type.option type.text) { default = null; };
  };
  implementation =
    { settings, ... }:
    let
      drivers = [ settings.package ] ++ settings.drivers;
      i686_presence = settings.i686.drivers != [ ];
      i686_programs = optional i686_presence (
        cymenixos.linux.i686_layout settings.i686.drivers
      );
      driver_packages = drivers ++ settings.i686.drivers;
      library_directories = map library_directory driver_packages;
      backend_directories = [
        "/usr/lib/gbm"
      ]
      ++ optional i686_presence "/usr/lib32/gbm";
      session_variables = [
        {
          name = "GBM_BACKENDS_PATH";
          separator = ":";
          value = concatStringsSep ":" backend_directories;
        }
        {
          name = "LD_LIBRARY_PATH";
          separator = ":";
          value = concatStringsSep ":" library_directories;
        }
      ];
    in
    {
      interface = {
        inherit session_variables;
        vulkan = "presence";
      };
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = drivers ++ i686_programs;
          inherit session_variables;
        })
      ]
      ++ optional (settings.kernel_driver != null) (
        contribution ports.flavors.startup.initramfs {
          modules.start = [ settings.kernel_driver ];
        }
      );
    };
}
