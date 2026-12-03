{ cymenixos }:
let
  passwords = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
in
[
  {
    name = "the manager of passwords of a flavor is an option";
    outcome = passwords.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the manager of passwords needs an activation";
    outcome = passwords.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the manager of passwords belongs to an account";
    outcome = map marker_name passwords.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the manager of passwords has no entry";
    outcome = passwords.entry;
    expectation = null;
  }
]
