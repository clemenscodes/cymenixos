{ cymenixos, ... }:
let
  bus_bridges = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) bus_bridges.markers;
in
[
  {
    name = "the bridges of buses cost an activation, may be left out and belong to the machine";
    outcome = {
      cost = bus_bridges.adapter_cost.name;
      presence = bus_bridges.presence.name;
      markers = marker_names;
      inherit (bus_bridges) entry;
    };
    expectation = {
      cost = "activation";
      presence = "option";
      markers = [ "authority.machine" ];
      entry = null;
    };
  }
]
