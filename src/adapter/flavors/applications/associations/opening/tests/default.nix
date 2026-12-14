{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree.ports.flavors.applications.associations) opening;
  error_variant = stated_error: stated_error.variant;
  errors =
    structure: value:
    map error_variant (
      type.errors {
        type = structure;
        inherit value;
      }
    );
  marker_name = marker: marker.name;
  filled_settings = filling {
    type = opening.settings;
    value = { };
  };
in
[
  {
    name = "the opening of a flavor is an option";
    outcome = opening.adapters.name;
    expectation = "optional";
  }
  {
    name = "a change of the opening needs an activation";
    outcome = opening.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the opening belongs to an account";
    outcome = map marker_name opening.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the opening starts the application itself by default";
    outcome = filled_settings.route;
    expectation = "application";
  }
  {
    name = "the opening goes through the portal where its route names it";
    outcome = errors opening.settings { route = "portal"; };
    expectation = [ ];
  }
  {
    name = "a route that is no application and no portal is a mismatch";
    outcome = errors opening.settings { route = "browser"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the opening depends on no role";
    outcome = opening.dependencies;
    expectation = { };
  }
  {
    name = "the interface of the opening states its program";
    outcome = errors opening.interface { program = "/bin/opener"; };
    expectation = [ ];
  }
  {
    name = "the interface of the opening without its program misses a field";
    outcome = errors opening.interface { };
    expectation = [ "field_absence" ];
  }
]
