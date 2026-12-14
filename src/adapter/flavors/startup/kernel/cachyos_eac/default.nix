{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos.linux) field_values;
  inherit (cymenixos)
    adapter
    ports
    structure
    type
    ;
  inherit (builtins) concatStringsSep;
  inherit (cymenixos.packages) callPackage lib;
  inherit (lib) optional unique;
  eac_parameters = [
    "lockdown=integrity"
    "iommu.passthrough=0"
    "lsm=landlock,lockdown,yama,integrity,bpf"
    "module.sig_enforce=1"
    "sysctl.kernel.kexec_load_disabled=1"
  ];
in
adapter {
  port = ports.flavors.startup.kernel;
  kernel_interfaces = [ "linux" ];
  dependencies.realizations.drivers = type.realizations "drivers" channels.drivers;
  name = "cachyos_eac";
  realizations = [
    "root"
    "boot"
    "kernel"
  ];
  settings = structure "cachyos_eac" {
    parameters = structure.list_field type.text;
    modules = structure.field cymenixos.linux.structures.kernel.modules {
      default = { };
    };
  };
  implementation =
    {
      node,
      settings,
      entries,
      dependencies,
      ...
    }:
    let
      receptions = cymenixos.linux.offer_values dependencies.realizations.drivers;
      module_set_name = module_set: concatStringsSep "." module_set.path;
      modules = callPackage ./package {
        module_set_names = unique (
          map module_set_name (field_values [ "modules" "sets" ] receptions)
        );
      };
    in
    {
      interface = {
        interface = "linux";
        image = "${modules}/bzImage";
        parameters = [
          "printk.devkmsg=on"
        ]
        ++ settings.parameters
        ++ eac_parameters
        ++ node.parameters
        ++ field_values [ "parameters" ] receptions;
        realization = {
          root = [
            (cymenixos.linux.kernel_configuration {
              inherit node modules;
              module_settings = settings.modules;
              driver_values = receptions;
            })
          ];
          kernel = [ { inherit modules; } ];
          boot = optional node.firmware_entry {
            firmware_entries = [ entries.flavor ];
          };
        };
      };
    };
}
