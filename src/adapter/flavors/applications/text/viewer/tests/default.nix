{ core, platform }:
let
  inherit (builtins) attrNames;
  inherit (core.module_system) cost presence;
  viewer = platform.tree.ports.flavors.applications.text.viewer;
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
    name = "the viewer of text has no entry and states only an exception of the appearance";
    outcome = {
      inherit (viewer) entry;
      appearance = viewer.settings.fields.appearance.type;
      names = attrNames viewer.settings.fields;
    };
    expectation = {
      entry = null;
      appearance = core.appearance.structures.exception;
      names = [ "appearance" ];
    };
  }
  {
    name = "the interface of the viewer of text is the application of every role";
    outcome = viewer.interface;
    expectation = platform.structures.applications.application;
  }
]
