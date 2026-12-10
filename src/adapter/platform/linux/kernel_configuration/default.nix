{ packages, process }:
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
  activation_succession = {
    predecessors = [ "activation" ];
  };
  tunable_invocation = process.invocation "${procps}/bin/sysctl" [
    "--quiet"
    "--load=/etc/sysctl.d/machine.conf"
  ];
in
{
  node,
  contributions,
  values,
  modules,
}:
let
  tunables = foldl' (merged: received: merged // received) node.tunables (
    catAttrs "tunables" contributions
  );
  blacklist_text = concatMapStrings blacklist_line (
    node.modules.refusals ++ values [ "modules" "refusals" ] contributions
  );
  contributed_configuration = concatMapStrings configuration_line (
    values [ "modules" "configuration" ] contributions
  );
  module_file = writeText "modprobe.conf" (
    node.modules.configuration + contributed_configuration + blacklist_text
  );
  tunable_line = name: "${name} = ${tunables.${name}}\n";
  tunable_file = writeText "sysctl.conf" (
    concatMapStrings tunable_line (attrNames tunables)
  );
  start_modules = unique (
    node.modules.start ++ values [ "modules" "start" ] contributions
  );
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
}
