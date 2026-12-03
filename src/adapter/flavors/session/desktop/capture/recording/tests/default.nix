{ cymenixos, ... }:
let
  inherit (cymenixos)
    type
    ;
  inherit (cymenixos.tree.ports.flavors.session.desktop.capture) recording;
  marker_name = marker: marker.name;
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = recording.settings;
        inherit value;
      }
    );
in
[
  {
    name = "the recording of a flavor is an option";
    outcome = recording.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the adapter of the recording needs an activation";
    outcome = recording.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the recording is a role of an account";
    outcome = map marker_name recording.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the recording has no entries";
    outcome = recording.entry;
    expectation = null;
  }
  {
    name = "the recording states no directory of its own";
    outcome = errors { directory = "/home/alice/Videos"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the recording requires the directories of the person";
    outcome = {
      inherit (recording.dependencies.directories) variant;
      inherit (recording.dependencies.directories.port) key;
    };
    expectation = {
      variant = "adapter";
      key = "flavors.(flavor).applications.files.directories";
    };
  }
  {
    name = "the interface of the recording is the interface of an application";
    outcome =
      recording.interface == cymenixos.linux.structures.applications.application;
    expectation = true;
  }
]
