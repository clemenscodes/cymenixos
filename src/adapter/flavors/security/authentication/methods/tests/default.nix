{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  methods = import ../. { inherit cymenixos; };
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = methods.settings;
        inherit value;
      }
    );
  filled = filling {
    type = methods.settings;
    value = { };
  };
  marker_name = marker: marker.name;
in
[
  {
    name = "every method of authentication is an entry";
    outcome = methods.entry;
    expectation = "method";
  }
  {
    name = "a method belongs to the machine";
    outcome = map marker_name methods.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a method applies to every purpose by default";
    outcome = filled.purposes;
    expectation = [ ];
  }
  {
    name = "a method with purposes conforms";
    outcome = errors {
      purposes = [
        "console_login"
        "elevation"
      ];
    };
    expectation = [ ];
  }
  {
    name = "a method names no service of a stack";
    outcome = errors { services = [ "sudo" ]; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a method refuses a purpose the stack does not know";
    outcome = errors { purposes = [ "sudo" ]; };
    expectation = [ "type_mismatch" ];
  }
]
