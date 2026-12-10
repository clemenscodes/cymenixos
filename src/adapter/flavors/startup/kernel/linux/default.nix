{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    ports
    structure
    type
    ;
  inherit (cymenixos.packages)
    aggregateModules
    callPackage
    lib
    linux
    linuxPackagesFor
    ;
  inherit (contribution) values;
  inherit (structure) field list_field;
  inherit (lib) getAttrFromPath optional unique;
  module_settings = structure "linux modules" {
    packages = list_field type.derivation;
  };
in
adapter {
  port = ports.flavors.startup.kernel;
  name = "linux";
  receivers = [
    ports.flavors.base.hierarchy
    ports.system.startup.bootloader
  ];
  settings = structure "linux" {
    package = field type.derivation { default = linux; };
    modules = field module_settings { default = { }; };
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
      inherit (settings) package;
      contributed_parameters = values [ "parameters" ] contributions;
      package_set = linuxPackagesFor package;
      patched_module_set =
        module_set:
        let
          plain_module_set = getAttrFromPath module_set.path package_set;
          patch_addition = previous: {
            patches = (previous.patches or [ ]) ++ module_set.patches;
          };
        in
        if module_set.patches == [ ] then
          plain_module_set
        else
          plain_module_set.overrideAttrs patch_addition;
      contributed_module_sets = map patched_module_set (
        unique (values [ "modules" "sets" ] contributions)
      );
      module_packages = settings.modules.packages ++ contributed_module_sets;
      module_sets = [ package.modules ] ++ module_packages;
      module_tree =
        if module_packages == [ ] then
          package.modules
        else
          aggregateModules module_sets;
      modules = callPackage ./module_signature {
        kernel = package;
        modules = module_tree;
      };
      inherit (package) target;
      signed_image = package_set.rebuildImage {
        inherit target;
        modulesTree = modules;
      };
    in
    {
      interface = {
        image = "${signed_image}/${target}";
        inherit modules;
        parameters = [
          "printk.devkmsg=on"
        ]
        ++ node.parameters
        ++ contributed_parameters;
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
