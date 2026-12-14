{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  keyring = import ../. { inherit cymenixos; };
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = keyring.settings;
        inherit value;
      }
    );
  interface_errors =
    value:
    map (interface_error: interface_error.variant) (
      type.errors {
        type = keyring.interface;
        inherit value;
      }
    );
  marker_name = marker: marker.name;
in
[
  {
    name = "a keyring belongs to the machine";
    outcome = map marker_name keyring.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a keyring unlocks with the login on a console by default";
    outcome = keyring.settings.fields.purposes.default;
    expectation = [ "console_login" ];
  }
  {
    name = "a keyring that names several purposes conforms";
    outcome = errors {
      purposes = [
        "console_login"
        "display_login"
      ];
    };
    expectation = [ ];
  }
  {
    name = "a keyring whose purposes are one text is no list";
    outcome = errors { purposes = "console_login"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a keyring names no service of a stack";
    outcome = errors { services = [ "login" ]; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a keyring refuses a setting it does not declare";
    outcome = errors { collection = [ ]; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a keyring depends on no port, since a program that reads it may serve its key agent";
    outcome = keyring.dependencies;
    expectation = { };
  }
  {
    name = "a keyring names no protocol, which belongs to the interface of its system";
    outcome = interface_errors { protocol = "secret_service"; };
    expectation = [ "field_excess" ];
  }
]
