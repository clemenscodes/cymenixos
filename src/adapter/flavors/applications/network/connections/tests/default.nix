{ cymenixos }:
let
  inherit (cymenixos.tree.ports.flavors.applications.network) connections;
  inherit (builtins) attrNames;
  marker_name = marker: marker.name;
in
[
  {
    name = "the connections of an account are an option of a flavor";
    outcome = connections.adapters.name;
    expectation = "optional";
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
  {
    name = "the connections read the panels alone";
    outcome = attrNames connections.dependencies;
    expectation = [ "panels" ];
  }
  {
    name = "the connections state no setting";
    outcome = attrNames connections.settings.fields;
    expectation = [ ];
  }
]
