{ cymenixos, ... }:
let
  inherit (cymenixos)
    type
    ;
  inherit (cymenixos.tree.ports.flavors.session.desktop.capture) screenshots;
  inherit (screenshots.dependencies) directories;
  marker_name = marker: marker.name;
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = screenshots.settings;
        inherit value;
      }
    );
in
[
  {
    name = "the capture of screenshots of a flavor is an option";
    outcome = screenshots.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the adapter of the screenshots needs an activation";
    outcome = screenshots.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the screenshots are a role of an account";
    outcome = map marker_name screenshots.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the screenshots have no entries";
    outcome = screenshots.entry;
    expectation = null;
  }
  {
    name = "the screenshots need no setting of the port";
    outcome = errors { };
    expectation = [ ];
  }
  {
    name = "a setting of the port of the screenshots is unknown";
    outcome = errors { extra = 1; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the screenshots require the directories of the person";
    outcome = {
      inherit (directories) variant;
      inherit (directories.port) key;
    };
    expectation = {
      variant = "adapter";
      key = "flavors.(flavor).applications.files.directories";
    };
  }
]
