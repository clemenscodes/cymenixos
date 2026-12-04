{ cymenixos, ... }:
let
  firmware = import ../. { inherit cymenixos; };
in
[
  {
    name = "the firmware of a pool belongs to the machine and states its partitions";
    outcome = {
      presence = firmware.presence.name;
      cost = firmware.adapter_cost.name;
      markers = map (marker: marker.name) firmware.markers;
      interface = builtins.attrNames firmware.interface.fields;
    };
    expectation = {
      presence = "option";
      cost = "installation";
      markers = [ "authority.machine" ];
      interface = [ "partitions" ];
    };
  }
]
