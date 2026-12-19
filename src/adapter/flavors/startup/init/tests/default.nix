{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree.ports.flavors.startup) init;
  runit = cymenixos.tree.nodes."flavors/startup/init".adapters.runit;
  inherit (runit.dependencies) logging;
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
    outcome = init.adapters.name;
    expectation = "required";
  }
  {
    name = "replacing the init costs a reboot";
    outcome = init.adapter_cost.name;
    expectation = "reboot";
  }
  {
    name =
      "the init depends on no port, and runit on the logging of its flavor where there is one,"
      + " on its userland and on the realizations of the channels bootloader, home, logging,"
      + " root, services and userland";
    outcome = {
      port_names = attrNames init.dependencies;
      adapter_names = attrNames runit.dependencies;
      channels = attrNames runit.dependencies.realizations;
      logging = {
        inherit (logging) variant;
        port = logging.element.port.key;
      };
    };
    expectation = {
      port_names = [ ];
      adapter_names = [
        "logging"
        "realizations"
        "userland"
      ];
      channels = [
        "bootloader"
        "home"
        "logging"
        "root"
        "services"
        "userland"
      ];
      logging = {
        variant = "option";
        port = "flavors.(flavor).base.logging";
      };
    };
  }
  {
    name = "an interface with a program and the entries of its generation conforms";
    outcome = interface_errors {
      program = "/usr/bin/init";
      generation_entries = [ ];
    };
    expectation = [ ];
  }
  {
    name = "an interface states no probe of the kernel restart by default";
    outcome =
      (cymenixos.filling {
        type = init.interface;
        value = {
          program = "/usr/bin/init";
          generation_entries = [ ];
        };
      }).kernel_restart_probe;
    expectation = null;
  }
  {
    name = "an interface with a probe of the kernel restart conforms";
    outcome = interface_errors {
      program = "/usr/bin/init";
      kernel_restart_probe = "/usr/bin/kernel-restart-probe";
      generation_entries = [ ];
    };
    expectation = [ ];
  }
  {
    name = "an interface without its program misses a field";
    outcome = interface_errors { generation_entries = [ ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a program that is a list is no text";
    outcome = interface_errors {
      program = [ "init" ];
      generation_entries = [ ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name =
      "the init restarts a service without a delay of its own, waits ten seconds for a dependency"
      + " and ends every process two seconds after the signal TERM by default";
    outcome = filling {
      type = init.settings;
      value = { };
    };
    expectation = {
      services = {
        restart.delay = null;
        readiness.retry = {
          interval.milliseconds = 100;
          time_bound.milliseconds = 10000;
        };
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
