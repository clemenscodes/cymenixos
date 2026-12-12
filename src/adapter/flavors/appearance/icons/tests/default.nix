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
  package = derivation {
    name = "theme";
    system = "x86_64-linux";
    builder = "/bin/sh";
  };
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
    name = "the interface of the icons states the name of their theme and its package";
    outcome = errors icons.interface {
      name = "Papirus-Dark";
      inherit package;
    };
    expectation = [ ];
  }
  {
    name = "the interface of the icons without its name misses a field";
    outcome = errors icons.interface { inherit package; };
    expectation = [ "field_absence" ];
  }
  {
    name = "the package of the icons is a derivation, never a text";
    outcome = errors icons.interface {
      name = "Papirus-Dark";
      package = "/nix/store/papirus";
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the icons offer no file of a program";
    outcome = errors icons.interface {
      name = "Papirus-Dark";
      inherit package;
      files.gtk = "/icons/gtk.css";
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "the icons read the theme of their user where the flavor states one";
    outcome = icons.dependencies.theme.variant;
    expectation = "option";
  }
  {
    name = "the icons take an exception of the appearance, empty by default";
    outcome =
      (cymenixos.filling {
        type = icons.settings;
        value = { };
      }).appearance.theme.presence;
    expectation = null;
  }
]
