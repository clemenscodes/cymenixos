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
    name = "a method applies to no service by default";
    outcome = filled.services;
    expectation = [ ];
  }
  {
    name = "a method has the position 0 by default";
    outcome = filled.position;
    expectation = 0;
  }
  {
    name = "a method with services and a position conforms";
    outcome = errors {
      services = [ "login" ];
      position = 2;
    };
    expectation = [ ];
  }
  {
    name = "a position that is text is no integer";
    outcome = errors { position = "first"; };
    expectation = [ "type_mismatch" ];
  }
]
