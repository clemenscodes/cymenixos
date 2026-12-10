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
    name = "a flavor may leave out the tools of screenshots";
    outcome = screenshots.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the adapter of a tool of screenshots needs an activation";
    outcome = screenshots.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a tool of screenshots is a role of an account";
    outcome = map marker_name screenshots.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a flavor selects its tools of screenshots side by side as a list of adapters";
    outcome = {
      cardinality = screenshots.adapters.name;
      inherit (screenshots) entry;
    };
    expectation = {
      cardinality = "list";
      entry = null;
    };
  }
  {
    name = "a tool of screenshots needs no setting of the port";
    outcome = errors { };
    expectation = [ ];
  }
  {
    name = "a setting of the port of a tool of screenshots is unknown";
    outcome = errors { extra = 1; };
    expectation = [ "field_excess" ];
  }
  {
    name = "every tool of screenshots requires the directories of the person";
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
