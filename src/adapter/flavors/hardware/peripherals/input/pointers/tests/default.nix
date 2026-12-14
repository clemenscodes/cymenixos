{ cymenixos, ... }:
let
  pointers = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) pointers.markers;
in
[
  {
    name = "the pointers are a list of adapters of the machine, optional, at an activation";
    outcome = {
      cost = pointers.adapter_cost.name;
      adapters = pointers.adapters.name;
      markers = marker_names;
      cardinality = pointers.adapters.name;
      inherit (pointers) entry;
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
