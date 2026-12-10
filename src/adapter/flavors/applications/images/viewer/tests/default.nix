{ cymenixos }:
let
  inherit (cymenixos) filling type;
  viewer = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
  interface_errors =
    value:
    map (interface_error: interface_error.variant) (
      type.errors {
        type = viewer.interface;
        inherit value;
      }
    );
  filled_interface = filling {
    type = viewer.interface;
    value.application.command = "program";
  };
in
[
  {
    name = "the viewer of images is an option of a flavor";
    outcome = viewer.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the viewer of images needs an activation";
    outcome = viewer.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the viewer of images is a role of a user";
    outcome = map marker_name viewer.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "every viewer of images is one of a list of adapters";
    outcome = viewer.adapters.name;
    expectation = "list";
  }
  {
    name = "the viewers of images name no default viewer by default";
    outcome =
      (filling {
        type = viewer.settings;
        value = { };
      }).default_viewer;
    expectation = null;
  }
  {
    name = "the viewer of images states the command of its program";
    outcome = interface_errors { application.command = "program"; };
    expectation = [ ];
  }
  {
    name = "the viewer of images without a command misses a field";
    outcome = interface_errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "the viewer of images has no entry and no media type by default";
    outcome = {
      inherit (filled_interface.application) desktop_entry media_types;
    };
    expectation = {
      desktop_entry = null;
      media_types = [ ];
    };
  }
]
