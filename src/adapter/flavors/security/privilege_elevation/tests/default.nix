{ core }:
let
  elevation = import ../. { inherit core; };
  marker_name = marker: marker.name;
in
[
  {
    name = "a privilege elevation is an option of its flavor";
    outcome = elevation.presence.name;
    expectation = "option";
  }
  {
    name = "a privilege elevation has no entry";
    outcome = elevation.entry;
    expectation = null;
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
    name = "a privilege elevation states its mechanism and its groups";
    outcome = builtins.attrNames elevation.interface.fields;
    expectation = [
      "groups"
      "mechanism"
    ];
  }
  {
    name = "a privilege elevation has no settings of its own";
    outcome = elevation.settings.fields;
    expectation = { };
  }
]
