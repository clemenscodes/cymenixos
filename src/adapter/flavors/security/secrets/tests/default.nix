{ core, platform }:
let
  inherit (builtins) head;
  inherit (core.module_system) filling type;
  secrets = import ../. { inherit core platform; };
  filled = filling {
    type = secrets.settings;
    value.files = [ { name = "mail/password"; } ];
  };
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = secrets.settings;
        inherit value;
      }
    );
  marker_name = marker: marker.name;
in
[
  {
    name = "a secrets port belongs to the machine";
    outcome = map marker_name secrets.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a flavor states no secret file by default";
    outcome = secrets.settings.fields.files.default;
    expectation = [ ];
  }
  {
    name = "a secret owned by the machine with the mode 0400 is the default";
    outcome = {
      inherit (head filled.files) owner mode;
    };
    expectation = {
      owner = null;
      mode = "0400";
    };
  }
  {
    name = "a secret with its name and its owner conforms";
    outcome = errors {
      files = [
        {
          name = "mail/password";
          owner = "alice";
          mode = "0440";
        }
      ];
    };
    expectation = [ ];
  }
  {
    name = "a secret without its name misses a field";
    outcome = errors { files = [ { owner = "alice"; } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a secret that is plain text is no secret";
    outcome = errors { files = [ "mail/password" ]; };
    expectation = [ "type_mismatch" ];
  }
]
