{ cymenixos, ... }:
let
  platform = import ../. { inherit cymenixos; };
in
[
  {
    name = "the platform of the firmware is required and belongs to the machine";
    outcome = {
      presence = platform.presence.name;
      cost = platform.adapter_cost.name;
      markers = map (marker: marker.name) platform.markers;
      interface = builtins.attrNames platform.interface.fields;
    };
    expectation = {
      presence = "requirement";
      cost = "installation";
      markers = [ "authority.machine" ];
      interface = [ "start" ];
    };
  }
]
