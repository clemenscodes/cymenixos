{ cymenixos, ... }:
let
  elevation = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
in
[
  {
    name = "a privilege elevation is an option of its flavor";
    outcome = elevation.presence.name;
    expectation = "option";
  }
  {
    name = "a flavor selects its programs of elevation side by side as a list of adapters";
    outcome = {
      cardinality = elevation.adapters.name;
      inherit (elevation) entry;
    };
    expectation = {
      cardinality = "list";
      entry = null;
    };
  }
  {
    name = "a privilege elevation costs an activation";
    outcome = elevation.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a privilege elevation belongs to the machine";
    outcome = map marker_name elevation.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a privilege elevation states no group in its interface";
    outcome = elevation.interface.fields;
    expectation = { };
  }
  {
    name = "a privilege elevation has no settings of its own";
    outcome = elevation.settings.fields;
    expectation = { };
  }
]
