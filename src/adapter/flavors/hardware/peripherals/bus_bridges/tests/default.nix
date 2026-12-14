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
      adapters = bus_bridges.adapters.name;
      markers = marker_names;
      cardinality = bus_bridges.adapters.name;
      inherit (bus_bridges) entry;
    };
    expectation = {
      cost = "activation";
      adapters = "list";
      markers = [ "authority.machine" ];
      cardinality = "list";
      entry = null;
    };
  }
]
