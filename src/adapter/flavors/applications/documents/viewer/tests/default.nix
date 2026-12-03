{ cymenixos }:
let
  inherit (cymenixos)
    cost
    filling
    presence
    type
    ;
  inherit (builtins) attrNames;
  inherit (cymenixos.tree.ports.flavors.applications.documents) viewer;
  filled_interface = filling {
    type = viewer.interface;
    value.application.command = "tool";
  };
  variant = stated_error: stated_error.variant;
  interface_errors =
    value:
    let
      stated_errors = type.errors {
        type = viewer.interface;
        inherit value;
      };
    in
    map variant stated_errors;
  marker_name = marker: marker.name;
in
[
  {
    name = "the viewer of documents is a role of an account";
    outcome = map marker_name viewer.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "an adapter of the viewer of documents costs an activation";
    outcome = viewer.adapter_cost;
    expectation = cost.activation;
  }
  {
    name = "a flavor may leave out the viewer of documents";
    outcome = viewer.presence;
    expectation = presence.option;
  }
  {
    name = "the viewer of documents has no entry and states only an exception of the appearance";
    outcome = {
      inherit (viewer) entry;
      appearance = viewer.settings.fields.appearance.type;
      names = attrNames viewer.settings.fields;
    };
    expectation = {
      entry = null;
      appearance = cymenixos.appearance.structures.exception;
      names = [ "appearance" ];
    };
  }
  {
    name = "the viewer of documents states its command and nothing else by default";
    outcome = filled_interface;
    expectation.application = {
      command = "tool";
      desktop_entry = null;
      media_types = [ ];
    };
  }
  {
    name = "the viewer of documents without its command misses a field";
    outcome = interface_errors { };
    expectation = [ "field_absence" ];
  }
]
