{ cymenixos }:
let
  inherit (cymenixos) filling type;
  editor = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
  interface_errors =
    value:
    map (interface_error: interface_error.variant) (
      type.errors {
        type = editor.interface;
        inherit value;
      }
    );
  filled_interface = filling {
    type = editor.interface;
    value.application.command = "program";
  };
in
[
  {
    name = "the editor of images is an option of a flavor";
    outcome = editor.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the editor of images needs an activation";
    outcome = editor.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the editor of images is a role of a user";
    outcome = map marker_name editor.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "every editor of images is one of a list of adapters";
    outcome = editor.adapters.name;
    expectation = "list";
  }
  {
    name = "the editors of images name no default editor by default";
    outcome =
      (filling {
        type = editor.settings;
        value = { };
      }).default_editor;
    expectation = null;
  }
  {
    name = "the editor of images states the command of its program";
    outcome = interface_errors { application.command = "program"; };
    expectation = [ ];
  }
  {
    name = "the editor of images without a command misses a field";
    outcome = interface_errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "the editor of images has no entry and no media type by default";
    outcome = {
      inherit (filled_interface.application) desktop_entry media_types;
    };
    expectation = {
      desktop_entry = null;
      media_types = [ ];
    };
  }
  {
    name = "every editor of images reads the theme where the flavor has one";
    outcome =
      cymenixos.tree.ports.flavors.applications.images.editor.dependencies.theme
      == type.option (type.adapter cymenixos.tree.ports.flavors.appearance.theme);
    expectation = true;
  }
  {
    name = "the editors of images state no exception of the appearance by default";
    outcome =
      (filling {
        type = editor.settings;
        value = { };
      }).appearance.theme.presence;
    expectation = null;
  }
]
