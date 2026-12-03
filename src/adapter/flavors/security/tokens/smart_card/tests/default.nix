{ cymenixos, ... }:
let
  token = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
in
[
  {
    name = "a smart card is an option of its flavor";
    outcome = token.presence.name;
    expectation = "option";
  }
  {
    name = "a smart card has no entry";
    outcome = token.entry;
    expectation = null;
  }
  {
    name = "a smart card costs an activation";
    outcome = token.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a smart card belongs to the machine";
    outcome = map marker_name token.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a smart card has no settings of its own";
    outcome = token.settings.fields;
    expectation = { };
  }
]
