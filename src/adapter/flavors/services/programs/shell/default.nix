{ cymenixos, ... }:
let
  inherit (cymenixos) adapter ports;
  inherit (cymenixos.linux) invocation_program;
in
adapter {
  port = ports.flavors.services.programs;
  name = "shell";
  kernel_interfaces = [ "linux" ];
  realizations = [ "services" ];
  implementation =
    {
      node,
      entries,
      ...
    }:
    let
      name = entries.program;
      program = invocation_program.executable {
        name = "service-${name}";
        inherit (node) invocations handoff rescue;
      };
      log_presence = node.output == "log";
      service = {
        inherit name;
        invocation.program = program;
        log = if log_presence then { inherit name; } else null;
      };
    in
    {
      interface.realization = {
        services = [ { services = [ service ]; } ];
      };
    };
}
