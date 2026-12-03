{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  authorities = import ../. { inherit cymenixos; };
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = authorities.settings;
        inherit value;
      }
    );
  filled = filling {
    type = authorities.settings;
    value = { };
  };
  marker_name = marker: marker.name;
in
[
  {
    name = "the certificate authorities belong to the machine";
    outcome = map marker_name authorities.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the root of Comodo AAA Services is excluded by default";
    outcome = filled.exclusions;
    expectation = [ "Comodo AAA Services root" ];
  }
  {
    name = "a flavor may exclude no authority";
    outcome = errors { exclusions = [ ]; };
    expectation = [ ];
  }
  {
    name = "an exclusion that is a number is no text";
    outcome = errors { exclusions = [ 1 ]; };
    expectation = [ "type_mismatch" ];
  }
]
