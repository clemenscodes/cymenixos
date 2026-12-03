{ core, packages, ... }:
let
  inherit (builtins) match;
  bus_name_readiness = packages.callPackage ../. { inherit core; };
  readiness = bus_name_readiness "org.freedesktop.login1";
in
[
  {
    name = "a service is ready once the bus knows an owner of its name";
    outcome = {
      inherit (readiness) variant;
      program = match ".*/bin/bus-name-presence" readiness.probe.program != null;
      arguments = map (argument: argument.text) readiness.probe.arguments;
    };
    expectation = {
      variant = "probe";
      program = true;
      arguments = [ "org.freedesktop.login1" ];
    };
  }
]
