{ cymenixos }:
let
  inherit (builtins) attrNames;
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
    name = "the port of the launchers of games depends on no port";
    outcome = attrNames launchers.dependencies;
    expectation = [ ];
  }
]
