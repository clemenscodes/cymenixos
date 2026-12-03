{ cymenixos, ... }:
let
  inherit (cymenixos)
    dependency
    table
    type
    ;
  inherit (cymenixos.tree.ports.flavors.session.desktop) notifications;
  marker_name = marker: marker.name;
  place_name = place: place.name;
  option_key = place: {
    inherit (place.type) variant;
    inherit (place.type.element.port) key;
  };
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = notifications.settings;
        inherit value;
      }
    );
in
[
  {
    name = "the center of the notifications of a flavor is an option";
    outcome = notifications.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the adapter of the notifications needs an activation";
    outcome = notifications.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the center of the notifications is a role of an account";
    outcome = map marker_name notifications.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the center of the notifications has no entries";
    outcome = notifications.entry;
    expectation = null;
  }
  {
    name = "the center of the notifications needs no setting of the port";
    outcome = errors { };
    expectation = [ ];
  }
  {
    name = "a setting of the port of the notifications is unknown";
    outcome = errors { extra = 1; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the notifications read the theme and the font of text where the flavor has them";
    outcome = table place_name option_key (
      dependency.places notifications.dependencies
    );
    expectation = {
      theme = {
        variant = "option";
        key = "flavors.(flavor).appearance.theme";
      };
      "fonts.text" = {
        variant = "option";
        key = "flavors.(flavor).appearance.fonts.text";
      };
      panel = {
        variant = "option";
        key = "flavors.(flavor).session.desktop.panel";
      };
    };
  }
]
