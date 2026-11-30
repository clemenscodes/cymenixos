{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) concatStringsSep;
  inherit (packages) buildEnv lib mesa;
  inherit (lib) optional optionals;
  inherit (core.module_system)
    adapter
    contribution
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
  receivers = [ ports.flavors.base.hierarchy ];
  settings = structure "mesa" {
    package = field type.derivation { default = mesa; };
    drivers = list_field type.derivation;
    i686 = field i686 { default = { }; };
  };
  implementation =
    { settings, ... }:
    let
      drivers = [ settings.package ] ++ settings.drivers;
      i686_presence = settings.i686.drivers != [ ];
      i686_drivers = buildEnv {
        name = "graphics-drivers-i686";
        paths = settings.i686.drivers;
      };
      driver_packages = drivers ++ settings.i686.drivers;
      library_directories = map library_directory driver_packages;
      backend_directories = [
        "/usr/lib/gbm"
      ]
      ++ optional i686_presence "/usr/lib32/gbm";
      i686_links = optional i686_presence {
        path = "/usr/lib32";
        target = "${i686_drivers}/lib";
      };
      i686_configuration_files = optionals i686_presence [
        {
          path = "/etc/glvnd/egl_vendor.d";
          source = "${i686_drivers}/share/glvnd/egl_vendor.d";
        }
        {
          path = "/etc/xdg/vulkan/icd.d";
          source = "${i686_drivers}/share/vulkan/icd.d";
        }
      ];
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
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = drivers;
          inherit session_variables;
          links = i686_links;
          configuration_files = i686_configuration_files;
        })
      ];
    };
}
