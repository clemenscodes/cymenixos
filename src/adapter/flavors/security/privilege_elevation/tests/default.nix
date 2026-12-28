{ cymenixos, ... }:
let
  elevation = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
in
[
  {
    name = "a privilege elevation is an option of its flavor";
    outcome = elevation.adapters.name;
    expectation = "list";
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
    name = "a privilege elevation retains the retention and the attempts of its program by default";
    outcome =
      (cymenixos.filling {
        type = elevation.settings;
        value = { };
      }).confirmation;
    expectation = {
      retention = null;
      attempts = null;
    };
  }
  {
    name = "a privilege elevation states no directory, which only its adapter knows";
    outcome =
      (cymenixos.filling {
        type = elevation.settings;
        value = { };
      })
        ? search_directories;
    expectation = false;
  }
]
