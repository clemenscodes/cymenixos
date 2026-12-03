{ cymenixos, ... }:
let
  module = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
in
[
  {
    name = "a trusted platform module is an option of its flavor";
    outcome = module.presence.name;
    expectation = "option";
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
    name = "a trusted platform module offers its dependents no interface";
    outcome = module.interface.fields;
    expectation = { };
  }
]
