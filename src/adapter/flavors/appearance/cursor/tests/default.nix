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
  package = derivation {
    name = "theme";
    system = "x86_64-linux";
    builder = "/bin/sh";
  };
in
[
  {
    name = "the cursor of a flavor is an option";
    outcome = cursor.adapters.name;
    expectation = "optional";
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
    name = "the interface of the cursor states its name, its size and its package";
    outcome = errors cursor.interface {
      name = "Bibata-Modern-Ice";
      size = 24;
      inherit package;
    };
    expectation = [ ];
  }
  {
    name = "the interface of the cursor states the variables of a session that name it";
    outcome = errors cursor.interface {
      name = "Bibata-Modern-Ice";
      size = 24;
      inherit package;
      session_variables = [
        {
          name = "XCURSOR_THEME";
          value = "Bibata-Modern-Ice";
          separator = null;
        }
      ];
    };
    expectation = [ ];
  }
  {
    name = "a variable of the session of the cursor without its value misses a field";
    outcome = errors cursor.interface {
      name = "Bibata-Modern-Ice";
      size = 24;
      inherit package;
      session_variables = [ { name = "XCURSOR_THEME"; } ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "the interface of the cursor without its name misses a field";
    outcome = errors cursor.interface {
      size = 24;
      inherit package;
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "the package of the cursor is a derivation, never a text";
    outcome = errors cursor.interface {
      name = "Bibata-Modern-Ice";
      size = 24;
      package = "/nix/store/bibata";
    };
    expectation = [ "type_mismatch" ];
  }
]
