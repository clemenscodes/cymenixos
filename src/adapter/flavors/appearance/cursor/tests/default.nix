{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  cursor = import ../. { inherit cymenixos; };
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
    type = cursor.settings;
    value = { };
  };
in
[
  {
    name = "the cursor of a flavor is an option";
    outcome = cursor.presence.name;
    expectation = "option";
  }
  {
    name = "replacing the cursor costs an activation";
    outcome = cursor.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the cursor is a role of a user";
    outcome = map marker_name cursor.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the cursor is sixteen pixels by default";
    outcome = filled_settings.size;
    expectation = 16;
  }
  {
    name = "the size of the cursor is a number, never a text";
    outcome = errors cursor.settings { size = "large"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the interface of the cursor states its name and its size";
    outcome = errors cursor.interface {
      name = "Bibata-Modern-Ice";
      size = 24;
    };
    expectation = [ ];
  }
  {
    name = "the interface of the cursor without its name misses a field";
    outcome = errors cursor.interface { size = 24; };
    expectation = [ "field_absence" ];
  }
]
