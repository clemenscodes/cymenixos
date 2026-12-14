{ cymenixos }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos.tree.ports.flavors.applications.files) sharing;
in
[
  {
    name = "every program of the sharing of files is one of a list of adapters";
    outcome = sharing.adapters.name;
    expectation = "list";
  }
  {
    name = "the sharing of files is a role of a user";
    outcome = map (marker: marker.name) sharing.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a flavor may leave out the sharing of files";
    outcome = sharing.adapters.name;
    expectation = "list";
  }
  {
    name = "an adapter of the sharing of files costs an activation";
    outcome = sharing.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a program of the sharing of files offers the interface of an application";
    outcome = sharing.interface == cymenixos.applications.structures.interface;
    expectation = true;
  }
  {
    name = "the port of the sharing of files depends on no port and states no setting";
    outcome = {
      dependencies = attrNames sharing.dependencies;
      settings = attrNames sharing.settings.fields;
    };
    expectation = {
      dependencies = [ ];
      settings = [ ];
    };
  }
]
