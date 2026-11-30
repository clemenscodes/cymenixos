{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) attrNames catAttrs foldl';
  inherit (packages)
    aggregateModules
    kmod
    lib
    linux
    procps
    writeText
    ;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (core) process;
  inherit (contribution) values;
  inherit (structure) field list_field;
  inherit (lib) concatMapStrings optional;
  module_settings = structure "linux modules" {
    packages = list_field type.derivation;
    start = list_field type.text;
    configuration = field type.text { default = ""; };
  };
  blacklist_line = module_name: "blacklist ${module_name}\n";
  activation_succession = {
    predecessors = [ "activation" ];
  };
  tunable_invocation = process.invocation "${procps}/bin/sysctl" [
    "--load=/etc/sysctl.d/machine.conf"
  ];
in
adapter {
  port = ports.flavors.startup.kernel;
  name = "linux";
  receivers = [ ports.flavors.base.hierarchy ];
  settings = structure "linux" {
    package = field type.derivation { default = linux; };
    parameters = list_field type.text;
    modules = field module_settings { default = { }; };
    tunables = field (type.map type.text) { default = { }; };
  };
  implementation =
    {
      settings,
      contributions,
      ...
    }:
    let
      inherit (settings) package;
      tunables = foldl' (merged: received: merged // received) settings.tunables (
        catAttrs "tunables" contributions
      );
      contributed_parameters = values [ "parameters" ] contributions;
      module_sets = [ package.modules ] ++ settings.modules.packages;
      modules =
        if settings.modules.packages == [ ] then
          package.modules
        else
          aggregateModules module_sets;
      blacklist_text = concatMapStrings blacklist_line (
        values [ "blacklisted_modules" ] contributions
      );
      module_file = writeText "modprobe.conf" (
        settings.modules.configuration + blacklist_text
      );
      tunable_line = name: "${name} = ${tunables.${name}}\n";
      tunable_file = writeText "sysctl.conf" (
        concatMapStrings tunable_line (attrNames tunables)
      );
      start_modules = settings.modules.start;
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
        image = "${package}/bzImage";
        inherit modules;
        parameters = settings.parameters ++ contributed_parameters;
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
