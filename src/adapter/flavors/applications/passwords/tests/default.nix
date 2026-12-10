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
    name = "every manager of passwords is one of a list of adapters";
    outcome = passwords.adapters.name;
    expectation = "list";
  }
]
