{ cymenixos, ... }:
let
  inherit (builtins) attrNames catAttrs foldl';
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
    structure
    type
    ;
  inherit (cymenixos.packages)
    aggregateModules
    callPackage
    kmod
    lib
    linux
    linuxPackagesFor
    procps
    writeText
    ;
  inherit (contribution) values;
  inherit (structure) field list_field;
  inherit (lib) concatMapStrings optional unique;
  module_settings = structure "linux modules" {
    packages = list_field type.derivation;
  };
  blacklist_line = module_name: "blacklist ${module_name}\n";
  activation_succession = {
    predecessors = [ "activation" ];
  };
  tunable_invocation = process.invocation "${procps}/bin/sysctl" [
    "--quiet"
    "--load=/etc/sysctl.d/machine.conf"
  ];
in
adapter {
  port = ports.flavors.startup.kernel;
  name = "linux";
  receivers = [ ports.flavors.base.hierarchy ];
  settings = structure "linux" {
    package = field type.derivation { default = linux; };
    modules = field module_settings { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      contributions,
      ...
    }:
    let
      inherit (settings) package;
      tunables = foldl' (merged: received: merged // received) node.tunables (
        catAttrs "tunables" contributions
      );
      contributed_parameters = values [ "parameters" ] contributions;
      package_set = linuxPackagesFor package;
      contributed_module_sets = map (name: package_set.${name}) (
        unique (values [ "module_sets" ] contributions)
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
      blacklist_text = concatMapStrings blacklist_line (
        node.modules.refusals ++ values [ "blacklisted_modules" ] contributions
      );
      module_file = writeText "modprobe.conf" (
        node.modules.configuration + blacklist_text
      );
      tunable_line = name: "${name} = ${tunables.${name}}\n";
      tunable_file = writeText "sysctl.conf" (
        concatMapStrings tunable_line (attrNames tunables)
      );
      start_modules = node.modules.start;
      module_invocation = process.invocation "${kmod}/bin/modprobe" (
        [ "--all" ] ++ start_modules
      );
      module_steps = optional (start_modules != [ ]) (
        process.step "kernel_modules" module_invocation activation_succession
      );
      tunable_steps = optional (tunables != { }) (
        process.step "kernel_tunables" tunable_invocation activation_succession
      );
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
        (contribution ports.flavors.base.hierarchy {
          programs = [ modules ];
          configuration_files = [
            {
              path = "/etc/modprobe.d/machine.conf";
              source = "${module_file}";
            }
            {
              path = "/etc/sysctl.d/machine.conf";
              source = "${tunable_file}";
            }
          ];
          steps = {
            start = module_steps;
            transition = tunable_steps;
          };
        })
      ];
    };
}
