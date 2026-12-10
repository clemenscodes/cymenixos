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
    name = "a flavor may leave out the recorders";
    outcome = recording.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the adapter of a recorder needs an activation";
    outcome = recording.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a recorder is a role of an account";
    outcome = map marker_name recording.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a flavor selects its recorders side by side as a list of adapters";
    outcome = {
      cardinality = recording.adapters.name;
      inherit (recording) entry;
    };
    expectation = {
      cardinality = "list";
      entry = null;
    };
  }
  {
    name = "a recorder states no directory of its own";
    outcome = errors { directory = "/home/alice/Videos"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "every recorder requires the directories of the person";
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
    name = "the interface of a recorder is the interface of an application";
    outcome =
      recording.interface == cymenixos.linux.structures.applications.application;
    expectation = true;
  }
]
