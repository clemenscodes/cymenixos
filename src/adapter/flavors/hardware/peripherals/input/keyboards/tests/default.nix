{ cymenixos, ... }:
let
  keyboards = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) keyboards.markers;
in
[
  {
    name = "the keyboards are a list of adapters of the machine, optional, at an activation";
    outcome = {
      cost = keyboards.adapter_cost.name;
      presence = keyboards.presence.name;
      markers = marker_names;
      cardinality = keyboards.adapters.name;
      inherit (keyboards) entry;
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
