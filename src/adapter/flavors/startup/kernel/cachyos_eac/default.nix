{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    ports
    structure
    type
    ;
  inherit (builtins) concatStringsSep;
  inherit (cymenixos.packages) callPackage lib;
  inherit (contribution) values;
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
  name = "cachyos_eac";
  receivers = [
    ports.flavors.base.hierarchy
    ports.system.startup.bootloader
  ];
  settings = structure "cachyos_eac" {
    parameters = structure.list_field type.text;
  };
  implementation =
    {
      node,
      settings,
      contributions,
      entries,
      ...
    }:
    let
      module_set_name = module_set: concatStringsSep "." module_set.path;
      modules = callPackage ./package {
        module_set_names = unique (
          map module_set_name (values [ "modules" "sets" ] contributions)
        );
      };
    in
    {
      interface = {
        image = "${modules}/bzImage";
        inherit modules;
        parameters = [
          "printk.devkmsg=on"
        ]
        ++ settings.parameters
        ++ eac_parameters
        ++ node.parameters
        ++ values [ "parameters" ] contributions;
      };
      contributions = [
        (contribution ports.flavors.base.hierarchy (
          cymenixos.linux.kernel_configuration {
            inherit
              node
              contributions
              values
              modules
              ;
          }
        ))
      ]
      ++ optional node.firmware_entry (
        contribution ports.system.startup.bootloader {
          firmware_entries = [ entries.flavor ];
        }
      );
    };
}
