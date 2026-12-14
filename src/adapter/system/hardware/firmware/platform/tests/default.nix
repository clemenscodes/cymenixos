{ cymenixos, ... }:
let
  platform = import ../. { inherit cymenixos; };
in
[
  {
    name = "the platform of the firmware is an option that belongs to the machine";
    outcome = {
      adapters = platform.adapters.name;
      cost = platform.adapter_cost.name;
      markers = map (marker: marker.name) platform.markers;
      interface = builtins.attrNames platform.interface.fields;
    };
    expectation = {
      adapters = "optional";
      cost = "installation";
      markers = [ "authority.machine" ];
      interface = [ "start" ];
    };
  }
]
