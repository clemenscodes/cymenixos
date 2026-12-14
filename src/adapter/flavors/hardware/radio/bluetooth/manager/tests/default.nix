{ cymenixos, ... }:
let
  manager = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) manager.markers;
in
[
  {
    name = "the managers are a list of adapters of the machine, optional, at an activation";
    outcome = {
      cost = manager.adapter_cost.name;
      adapters = manager.adapters.name;
      markers = marker_names;
      cardinality = manager.adapters.name;
      inherit (manager) entry;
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
