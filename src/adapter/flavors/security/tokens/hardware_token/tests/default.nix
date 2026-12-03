{ cymenixos, ... }:
let
  token = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
in
[
  {
    name = "a hardware token is an option of its flavor";
    outcome = token.presence.name;
    expectation = "option";
  }
  {
    name = "a hardware token has no entry";
    outcome = token.entry;
    expectation = null;
  }
  {
    name = "a hardware token costs an activation";
    outcome = token.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a hardware token belongs to the machine";
    outcome = map marker_name token.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a hardware token has no settings of its own";
    outcome = token.settings.fields;
    expectation = { };
  }
]
