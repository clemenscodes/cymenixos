{ cymenixos }:
let
  inherit (cymenixos) cost filling presence;
  inherit (builtins) attrNames;
  inherit (cymenixos.tree.ports.flavors.applications.text) viewer;
  marker_name = marker: marker.name;
in
[
  {
    name = "the viewer of text is a role of an account";
    outcome = map marker_name viewer.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "an adapter of the viewer of text costs an activation";
    outcome = viewer.adapter_cost;
    expectation = cost.activation;
  }
  {
    name = "a flavor may leave out the viewer of text";
    outcome = viewer.presence;
    expectation = presence.option;
  }
  {
    name = "the viewers of text are a list of adapters with their default and their exception";
    outcome = {
      adapters = viewer.adapters.name;
      appearance = viewer.settings.fields.appearance.type;
      names = attrNames viewer.settings.fields;
    };
    expectation = {
      adapters = "list";
      appearance = cymenixos.appearance.structures.exception;
      names = [
        "appearance"
        "default_viewer"
      ];
    };
  }
  {
    name = "the viewers of text name no default viewer by default";
    outcome =
      (filling {
        type = viewer.settings;
        value = { };
      }).default_viewer;
    expectation = null;
  }
  {
    name = "the interface of the viewer of text is the application of every role";
    outcome = viewer.interface;
    expectation = cymenixos.linux.structures.applications.tool_interface;
  }
]
