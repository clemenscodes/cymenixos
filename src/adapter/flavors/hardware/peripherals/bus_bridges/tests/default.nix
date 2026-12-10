{ cymenixos, ... }:
let
  bus_bridges = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) bus_bridges.markers;
in
[
  {
    name = "the bridges are a list of adapters of the machine, optional, at an activation";
    outcome = {
      cost = bus_bridges.adapter_cost.name;
      presence = bus_bridges.presence.name;
      markers = marker_names;
      cardinality = bus_bridges.adapters.name;
      inherit (bus_bridges) entry;
    };
    expectation = {
      cost = "activation";
      presence = "option";
      markers = [ "authority.machine" ];
      cardinality = "list";
      entry = null;
    };
  }
]
