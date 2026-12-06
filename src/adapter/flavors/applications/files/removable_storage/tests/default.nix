{ cymenixos }:
let
  inherit (cymenixos.tree.ports.flavors.applications.files) removable_storage;
  marker_name = marker: marker.name;
in
[
  {
    name = "the removable storage of a person is an option of a flavor";
    outcome = removable_storage.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the adapter of the removable storage needs an activation";
    outcome = removable_storage.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the removable storage is a role of an account";
    outcome = map marker_name removable_storage.markers;
    expectation = [ "authority.account" ];
  }
]
