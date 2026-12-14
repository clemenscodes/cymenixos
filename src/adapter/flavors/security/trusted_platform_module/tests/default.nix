{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  module = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
in
[
  {
    name = "a trusted platform module is an option of its flavor";
    outcome = module.adapters.name;
    expectation = "optional";
  }
  {
    name = "a trusted platform module has no entry";
    outcome = module.entry;
    expectation = null;
  }
  {
    name = "a trusted platform module costs an activation";
    outcome = module.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a trusted platform module belongs to the machine";
    outcome = map marker_name module.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a trusted platform module has no settings of its own";
    outcome = module.settings.fields;
    expectation = { };
  }
  {
    name = "a trusted platform module offers its sealing and its unsealing in the initramfs";
    outcome = {
      interface = attrNames module.interface.fields;
      sealing = attrNames module.interface.fields.sealing.type.fields;
      unsealing = attrNames module.interface.fields.unsealing.type.fields;
    };
    expectation = {
      interface = [
        "sealing"
        "unsealing"
      ];
      sealing = [
        "program"
        "verification"
      ];
      unsealing = [
        "contents"
        "modules"
        "program"
      ];
    };
  }
]
