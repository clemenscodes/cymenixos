{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  icons = import ../. { inherit cymenixos; };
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
in
[
  {
    name = "the icons of a flavor are an option";
    outcome = icons.presence.name;
    expectation = "option";
  }
  {
    name = "replacing the icons costs an activation";
    outcome = icons.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the icons are a role of a user";
    outcome = map marker_name icons.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the icons have no entry";
    outcome = icons.entry;
    expectation = null;
  }
  {
    name = "the interface of the icons states the name of their theme";
    outcome = errors icons.interface { name = "Papirus-Dark"; };
    expectation = [ ];
  }
  {
    name = "the interface of the icons without its name misses a field";
    outcome = errors icons.interface { };
    expectation = [ "field_absence" ];
  }
  {
    name = "the icons offer no file or package of a program";
    outcome = errors icons.interface {
      name = "Papirus-Dark";
      package = "/nix/store/papirus";
    };
    expectation = [ "field_excess" ];
  }
]
