{
  packages,
  process,
  field_values,
}:
let
  inherit (builtins) attrNames catAttrs foldl';
  inherit (packages)
    kmod
    lib
    procps
    writeText
    ;
  inherit (lib) concatMapStrings optional unique;
  blacklist_line = module_name: "blacklist ${module_name}\n";
  configuration_line = line: "${line}\n";
  tunable_invocation = process.invocation "${procps}/bin/sysctl" [
    "--quiet"
    "--load=/etc/sysctl.d/machine.conf"
  ];
in
{
  node,
  module_settings,
  driver_values,
  modules,
}:
let
  tunables = foldl' (merged: received: merged // received) node.tunables (
    catAttrs "tunables" driver_values
  );
  blacklist_text = concatMapStrings blacklist_line (
    module_settings.refusals ++ field_values [ "modules" "refusals" ] driver_values
  );
  offered_configuration = concatMapStrings configuration_line (
    field_values [ "modules" "configuration" ] driver_values
  );
  module_file = writeText "modprobe.conf" (
    module_settings.configuration + offered_configuration + blacklist_text
  );
  tunable_line = name: "${name} = ${tunables.${name}}\n";
  tunable_file = writeText "sysctl.conf" (
    concatMapStrings tunable_line (attrNames tunables)
  );
  start_modules = unique (
    module_settings.start ++ field_values [ "modules" "start" ] driver_values
  );
  module_loading = process.invocation "${kmod}/bin/modprobe" (
    [ "--all" ] ++ start_modules
  );
  module_invocation = module_loading // {
    necessity = "none";
  };
  module_invocations = optional (start_modules != [ ]) module_invocation;
  tunable_invocations = optional (tunables != { }) tunable_invocation;
in
{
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
  phases = {
    start = module_invocations;
    transition = tunable_invocations;
  };
}
