{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    ports
    ;
  inherit (cymenixos.packages) callPackage lib;
  inherit (contribution) values;
  inherit (lib) optional unique;
in
adapter {
  port = ports.flavors.startup.kernel;
  name = "cachyos_eac";
  receivers = [
    ports.flavors.base.hierarchy
    ports.system.startup.bootloader
  ];
  implementation =
    {
      node,
      contributions,
      entries,
      ...
    }:
    let
      modules = callPackage ./package {
        module_set_names = unique (values [ "module_sets" ] contributions);
      };
    in
    {
      interface = {
        image = "${modules}/bzImage";
        inherit modules;
        parameters = [
          "printk.devkmsg=on"
          "loglevel=7"
          "lockdown=integrity"
          "iommu.passthrough=0"
          "lsm=landlock,lockdown,yama,integrity,bpf"
          "module.sig_enforce=1"
          "sysctl.kernel.kexec_load_disabled=1"
        ]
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
