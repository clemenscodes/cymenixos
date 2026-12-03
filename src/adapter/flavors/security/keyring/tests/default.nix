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
  marker_name = marker: marker.name;
in
[
  {
    name = "a keyring belongs to the machine";
    outcome = map marker_name keyring.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a keyring unlocks with the login service by default";
    outcome = keyring.settings.fields.services.default;
    expectation = [ "login" ];
  }
  {
    name = "a keyring that names several services conforms";
    outcome = errors {
      services = [
        "login"
        "greetd"
      ];
    };
    expectation = [ ];
  }
  {
    name = "a keyring whose services are one text is no list";
    outcome = errors { services = "login"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a keyring refuses a setting it does not declare";
    outcome = errors { collection = [ ]; };
    expectation = [ "field_excess" ];
  }
]
