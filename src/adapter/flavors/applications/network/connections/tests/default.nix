{ cymenixos }:
let
  inherit (cymenixos.tree.ports.flavors.applications.network) connections;
  marker_name = marker: marker.name;
in
[
  {
    name = "the connections of a person are an option of a flavor";
    outcome = connections.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the adapter of the connections needs an activation";
    outcome = connections.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the connections are a role of an account";
    outcome = map marker_name connections.markers;
    expectation = [ "authority.account" ];
  }
]
