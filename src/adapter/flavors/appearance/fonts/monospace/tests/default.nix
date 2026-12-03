{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  font = import ../. { inherit cymenixos; };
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
    type = font.settings;
    value = { };
  };
  package = derivation {
    name = "font";
    system = "x86_64-linux";
    builder = "/bin/sh";
  };
in
[
  {
    name = "the monospaced font is an option";
    outcome = font.presence.name;
    expectation = "option";
  }
  {
    name = "replacing the monospaced font costs an activation";
    outcome = font.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the monospaced font is a role of a user";
    outcome = map marker_name font.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the monospaced font is twelve points by default";
    outcome = filled_settings.size;
    expectation = 12;
  }
  {
    name = "the size of the monospaced font is a number, never a text";
    outcome = errors font.settings { size = "twelve"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the monospaced font offers its family, its size and its files";
    outcome = errors font.interface {
      family = "Iosevka";
      size = 12;
      inherit package;
    };
    expectation = [ ];
  }
  {
    name = "the monospaced font without its family misses a field";
    outcome = errors font.interface {
      size = 12;
      inherit package;
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "the package of the monospaced font is a derivation, never a text";
    outcome = errors font.interface {
      family = "Iosevka";
      size = 12;
      package = "iosevka";
    };
    expectation = [ "type_mismatch" ];
  }
]
