{ core, platform }:
let
  inherit (builtins) mapAttrs;
  inherit (core.module_system) type;
  notifications = platform.tree.ports.flavors.session.desktop.notifications;
  marker_name = marker: marker.name;
  option_key = _: dependency: {
    inherit (dependency) variant;
    key = dependency.element.port.key;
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
    outcome = mapAttrs option_key notifications.dependencies;
    expectation = {
      theme = {
        variant = "option";
        key = "flavors.(flavor).appearance.theme";
      };
      text_font = {
        variant = "option";
        key = "flavors.(flavor).appearance.fonts.text";
      };
    };
  }
]
