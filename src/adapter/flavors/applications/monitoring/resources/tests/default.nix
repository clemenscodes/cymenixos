{ cymenixos }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree.ports.flavors.applications.monitoring) resources;
  errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = resources.settings;
        inherit value;
      }
    );
  marker_name = marker: marker.name;
in
[
  {
    name = "the monitor of the resources is an option";
    outcome = resources.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the monitor of the resources needs an activation";
    outcome = resources.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the monitor of the resources belongs to a person";
    outcome = map marker_name resources.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "every monitor of the resources is one of a list of adapters";
    outcome = resources.adapters.name;
    expectation = "list";
  }
  {
    name = "the monitor of the resources has no setting of its port";
    outcome = errors { interval = 2; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the exception of the appearance states no color by default";
    outcome =
      (filling {
        type = resources.settings;
        value = { };
      }).appearance.theme.palette.accent;
    expectation = null;
  }
  {
    name = "a color of the exception of the appearance is a text, never a number";
    outcome = errors { appearance.theme.palette.accent = 1; };
    expectation = [ "type_mismatch" ];
  }
]
