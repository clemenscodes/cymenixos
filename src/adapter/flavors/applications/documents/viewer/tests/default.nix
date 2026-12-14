{ cymenixos }:
let
  inherit (cymenixos)
    cost
    filling
    type
    ;
  inherit (builtins) attrNames;
  inherit (cymenixos.tree.ports.flavors.applications.documents) viewer;
  inherit (cymenixos.tree.nodes."flavors/applications/documents/viewer".adapters)
    zathura
    ;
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
  inherit (cymenixos.tree.ports.flavors) appearance;
  inherit (cymenixos.tree.ports.flavors.applications.text) editors;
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
    outcome = viewer.adapters.name;
    expectation = "list";
  }
  {
    name = "the viewers of documents are a list of adapters with their default and their exception";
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
        "selection"
      ];
    };
  }
  {
    name = "the viewers read the theme and the monospace font, and zathura the editors";
    outcome = {
      theme =
        viewer.dependencies.theme == type.option (type.adapter appearance.theme);
      monospace =
        viewer.dependencies.fonts.monospace
        == type.option (type.adapter appearance.fonts.monospace);
      port_editors = viewer.dependencies ? editors;
      editors = zathura.dependencies.editors == type.map (type.adapter editors);
    };
    expectation = {
      theme = true;
      monospace = true;
      port_editors = false;
      editors = true;
    };
  }
  {
    name = "a selection goes to the primary selection by default";
    outcome =
      (filling {
        type = viewer.settings;
        value = { };
      }).selection.target;
    expectation = "primary";
  }
  {
    name = "the target of a selection is a target the port knows";
    outcome = map variant (
      type.errors {
        type = viewer.settings;
        value.selection.target = "secondary";
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the viewers of documents name no default viewer by default";
    outcome =
      (filling {
        type = viewer.settings;
        value = { };
      }).default_viewer;
    expectation = null;
  }
  {
    name = "the viewer of documents states its command and nothing else by default";
    outcome = filled_interface;
    expectation = {
      default_selection = false;
      aliases = { };
      application = {
        command = "tool";
        media_types = [ ];
      };
    };
  }
  {
    name = "the viewer of documents without its command misses a field";
    outcome = interface_errors { };
    expectation = [ "field_absence" ];
  }
]
