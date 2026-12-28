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
  location_name = location: location.name;
  option_key = location: {
    inherit (location.type) variant;
    inherit (location.type.element.port) key;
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
    outcome = notifications.adapters.name;
    expectation = "optional";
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
    name = "the notifications retain the defaults of their program by default";
    outcome = filled_settings;
    expectation = {
      position = {
        horizontal_alignment = "right";
        vertical_alignment = "top";
      };
      expiry = {
        low_urgency.milliseconds = 5000;
        normal_urgency.milliseconds = 10000;
        critical_urgency = null;
      };
      popup.width = 500;
      transition.milliseconds = 200;
    };
  }
  {
    name = "the position of the notifications is a side of the screen, never a corner";
    outcome = errors { position.horizontal_alignment = "top_left"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an expiry of the notifications is a duration, never a count of seconds";
    outcome = errors { expiry.normal_urgency = 10; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting of the port of the notifications is unknown";
    outcome = errors { extra = 1; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the notifications read the theme and the font of text where the flavor has them";
    outcome = table location_name option_key (
      dependency.locations notifications.dependencies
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
