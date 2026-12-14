{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  flash = import ../. { inherit cymenixos; };
in
[
  {
    name = "the flash is an option of the machine that states its writer";
    outcome = {
      adapters = flash.adapters.name;
      cost = flash.adapter_cost.name;
      markers = map (marker: marker.name) flash.markers;
      settings = attrNames flash.settings.fields;
      interface = attrNames flash.interface.fields;
    };
    expectation = {
      adapters = "optional";
      cost = "activation";
      markers = [ "authority.machine" ];
      settings = [ "signature" ];
      interface = [ "writer" ];
    };
  }
]
