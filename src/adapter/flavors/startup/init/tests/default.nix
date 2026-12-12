{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree.ports.flavors.startup) init;
  inherit (init.dependencies) logging;
  settings_errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = init.settings;
        inherit value;
      }
    );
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
  {
    name =
      "the init restarts a service without a delay of its own, checks a dependency once"
      + " and ends every process two seconds after the signal TERM by default";
    outcome = filling {
      type = init.settings;
      value = { };
    };
    expectation = {
      services = {
        restart.delay = null;
        readiness.retry = null;
      };
      shutdown.termination.delay.milliseconds = 2000;
    };
  }
  {
    name = "a declared delay of the restart and a retry of the readiness conform";
    outcome = settings_errors {
      services = {
        restart.delay.milliseconds = 5000;
        readiness.retry = {
          interval.milliseconds = 100;
          time_bound.milliseconds = 15000;
        };
      };
    };
    expectation = [ ];
  }
  {
    name = "a retry of the readiness without its time bound misses a field";
    outcome = settings_errors {
      services.readiness.retry.interval.milliseconds = 100;
    };
    expectation = [ "field_absence" ];
  }
]
