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
      presence = pointers.presence.name;
      markers = marker_names;
      cardinality = pointers.adapters.name;
      inherit (pointers) entry;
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
