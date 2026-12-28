{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  tunnels = import ../. { inherit cymenixos; };
  variant = stated_error: stated_error.variant;
  errors =
    value:
    map variant (
      type.errors {
        type = tunnels.settings;
        inherit value;
      }
    );
  minimal = {
    interface_name = "wg0";
    addresses = [ "10.0.0.2/32" ];
  };
  filled = filling {
    type = tunnels.settings;
    value = minimal;
  };
in
[
  {
    name = "a tunnel is an entry named tunnel";
    outcome = tunnels.entry;
    expectation = "tunnel";
  }
  {
    name = "a tunnel without routes conforms";
    outcome = errors minimal;
    expectation = [ ];
  }
  {
    name = "a tunnel states no route by default";
    outcome = filled.routes;
    expectation = [ ];
  }
  {
    name = "a tunnel without its interface name misses a field";
    outcome = errors { addresses = [ ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a tunnel states no key, which belongs to its adapter";
    outcome = errors (minimal // { private_key_file = "/run/secrets/wg0"; });
    expectation = [ "field_excess" ];
  }
  {
    name = "a route of a tunnel without its metric misses a field";
    outcome = errors (
      minimal
      // {
        routes = [ { destination = "10.1.0.0/16"; } ];
      }
    );
    expectation = [ "field_absence" ];
  }
  {
    name = "a tunnel retains the MTU of its adapter and no name server by default";
    outcome = {
      inherit (filled) transmission_unit name_servers;
    };
    expectation = {
      transmission_unit.maximum = null;
      name_servers = [ ];
    };
  }
  {
    name = "a tunnel may go without a resolution of names";
    outcome = tunnels.dependencies.name_resolution.variant;
    expectation = "option";
  }
]
