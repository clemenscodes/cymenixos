{ cymenixos }:
let
  inherit (cymenixos) type;
  inherit (cymenixos.tree.ports.flavors) input;
  inherit (cymenixos.tree.ports.flavors.applications.games) launchers;
  marker_name = marker: marker.name;
in
[
  {
    name = "every launcher of games is an entry of its own";
    outcome = launchers.adapters.name;
    expectation = "multiple";
  }
  {
    name = "the launchers of games belong to an account";
    outcome = map marker_name launchers.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the launchers of games read the keyboard of the flavor where it has one";
    outcome =
      launchers.dependencies.keyboard == type.option (type.adapter input.keyboard);
    expectation = true;
  }
]
