{ cymenixos, ... }:
let
  keyboards = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) keyboards.markers;
in
[
  {
    name = "the keyboards cost an activation, may be left out and belong to the machine";
    outcome = {
      cost = keyboards.adapter_cost.name;
      presence = keyboards.presence.name;
      markers = marker_names;
      inherit (keyboards) entry;
    };
    expectation = {
      cost = "activation";
      presence = "option";
      markers = [ "authority.machine" ];
      entry = null;
    };
  }
]
