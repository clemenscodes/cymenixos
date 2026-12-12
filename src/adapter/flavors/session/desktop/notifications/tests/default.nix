{ cymenixos, ... }:
let
  inherit (builtins) removeAttrs;
  inherit (cymenixos)
    dependency
    filling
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
  filled_settings = removeAttrs (filling {
    type = notifications.settings;
    value = { };
  }) [ "appearance" ];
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
    name = "the notifications keep the defaults of their program by default";
    outcome = filled_settings;
    expectation = {
      position = {
        horizontal = "right";
        vertical = "top";
      };
      expiry = {
        low.milliseconds = 5000;
        normal.milliseconds = 10000;
        critical = null;
      };
      popup.width = 500;
      transition.milliseconds = 200;
    };
  }
  {
    name = "the position of the notifications is a side of the screen, never a corner";
    outcome = errors { position.horizontal = "top_left"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an expiry of the notifications is a duration, never a count of seconds";
    outcome = errors { expiry.normal = 10; };
    expectation = [ "type_mismatch" ];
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
      panels = {
        variant = "map";
        key = "flavors.(flavor).session.desktop.panel";
      };
    };
  }
  {
    name = "the center of the notifications states the program that sends them";
    outcome = map (interface_error: interface_error.variant) (
      type.errors {
        type = notifications.interface;
        value = { };
      }
    );
    expectation = [ "field_absence" ];
  }
]
