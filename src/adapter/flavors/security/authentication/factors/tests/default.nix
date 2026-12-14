{ cymenixos, ... }:
let
  factors = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
in
[
  {
    name = "every factor of authentication is an entry";
    outcome = factors.entry;
    expectation = "factor";
  }
  {
    name = "a factor belongs to the machine";
    outcome = map marker_name factors.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a factor is an option of its flavor";
    outcome = factors.adapters.name;
    expectation = "multiple";
  }
  {
    name = "a factor costs an activation";
    outcome = factors.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a factor has no settings";
    outcome = factors.settings.fields;
    expectation = { };
  }
]
