{ core, platform }:
let
  inherit (builtins) attrNames;
  inherit (core.module_system) type;
  init = platform.tree.ports.flavors.startup.init;
  inherit (init.dependencies) logging;
  interface_errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = init.interface;
        inherit value;
      }
    );
in
[
  {
    name = "every flavor requires an init";
    outcome = init.presence.name;
    expectation = "requirement";
  }
  {
    name = "replacing the init costs a reboot";
    outcome = init.adapter_cost.name;
    expectation = "reboot";
  }
  {
    name = "the init depends on the logging of its flavor where there is one";
    outcome = {
      names = attrNames init.dependencies;
      inherit (logging) variant;
      port = logging.element.port.key;
    };
    expectation = {
      names = [ "logging" ];
      variant = "option";
      port = "flavors.(flavor).base.logging";
    };
  }
  {
    name = "an interface with a program conforms";
    outcome = interface_errors { program = "/usr/bin/init"; };
    expectation = [ ];
  }
  {
    name = "an interface without its program misses a field";
    outcome = interface_errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "a program that is a list is no text";
    outcome = interface_errors { program = [ "init" ]; };
    expectation = [ "type_mismatch" ];
  }
]
