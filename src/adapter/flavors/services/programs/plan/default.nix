{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    plan_file
    ports
    ;
in
adapter {
  port = ports.flavors.services.programs;
  name = "plan";
  receivers = [ ports.flavors.startup.init ];
  implementation =
    {
      node,
      entries,
      ...
    }:
    let
      name = entries.program;
      plan = plan_file.executable "service-${name}" {
        inherit (node) steps handoff rescue;
      };
      log_presence = node.output == "log";
      service = {
        inherit name;
        invocation.program = "${plan}";
        log = if log_presence then { inherit name; } else null;
      };
    in
    {
      contributions = [
        (contribution ports.flavors.startup.init { services = [ service ]; })
      ];
    };
}
