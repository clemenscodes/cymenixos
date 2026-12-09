{ packages, process }:
let
  inherit (builtins) attrNames catAttrs foldl';
  inherit (packages)
    kmod
    lib
    procps
    writeText
    ;
  inherit (lib) concatMapStrings optional;
  blacklist_line = module_name: "blacklist ${module_name}\n";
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
