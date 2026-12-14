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
  inherit (cymenixos.packages)
    aggregateModules
    callPackage
    lib
    linux
    linuxPackagesFor
    ;
  inherit (structure) field list_field;
  inherit (lib) getAttrFromPath optional unique;
  module_settings = structure "linux modules" (
    cymenixos.linux.structures.kernel.modules.fields
    // {
      packages = list_field type.derivation;
    }
  );
in
adapter {
  port = ports.flavors.startup.kernel;
  kernel_interfaces = [ "linux" ];
  dependencies.realizations.drivers = type.realizations "drivers" channels.drivers;
  name = "linux";
  realizations = [
    "root"
    "boot"
    "kernel"
  ];
  settings = structure "linux" {
    package = field type.derivation { default = linux; };
    modules = field module_settings { default = { }; };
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
      inherit (settings) package;
      offered_parameters = field_values [ "parameters" ] receptions;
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
      offered_module_sets = map patched_module_set (
        unique (field_values [ "modules" "sets" ] receptions)
      );
      module_packages = settings.modules.packages ++ offered_module_sets;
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
        interface = "linux";
        image = "${signed_image}/${target}";
        parameters = [
          "printk.devkmsg=on"
        ]
        ++ node.parameters
        ++ offered_parameters;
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
