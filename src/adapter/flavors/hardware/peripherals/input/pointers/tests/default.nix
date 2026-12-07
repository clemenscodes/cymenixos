{ cymenixos, ... }:
let
  pointers = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) pointers.markers;
in
[
  {
    name = "the pointers cost an activation, may be left out and belong to the machine";
    outcome = {
      cost = pointers.adapter_cost.name;
      presence = pointers.presence.name;
      markers = marker_names;
      inherit (pointers) entry;
    };
    expectation = {
      cost = "activation";
      presence = "option";
      markers = [ "authority.machine" ];
      entry = null;
    };
  }
]
