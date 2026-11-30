{ core, platform }:
let
  inherit (builtins) mapAttrs;
  inherit (core.module_system) type;
  panel = platform.tree.ports.flavors.session.desktop.panel;
  marker_name = marker: marker.name;
  option_key = _: dependency: {
    inherit (dependency) variant;
    key = dependency.element.port.key;
  };
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = panel.settings;
        inherit value;
      }
    );
in
[
  {
    name = "the panel of a flavor is an option";
    outcome = panel.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the adapter of the panel needs an activation";
    outcome = panel.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the panel is a role of an account";
    outcome = map marker_name panel.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the panel has no entries";
    outcome = panel.entry;
    expectation = null;
  }
  {
    name = "the panel needs no setting of the port";
    outcome = errors { };
    expectation = [ ];
  }
  {
    name = "a setting of the port of the panel is unknown";
    outcome = errors { extra = 1; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the panel takes an exception of the appearance";
    outcome = errors { appearance.fonts.monospace.size = 14; };
    expectation = [ ];
  }
  {
    name = "the panel reads the theme, the monospace font and the mail where the flavor has them";
    outcome = mapAttrs option_key panel.dependencies;
    expectation = {
      theme = {
        variant = "option";
        key = "flavors.(flavor).appearance.theme";
      };
      monospace_font = {
        variant = "option";
        key = "flavors.(flavor).appearance.fonts.monospace";
      };
      mail_synchronization = {
        variant = "option";
        key = "flavors.(flavor).applications.mail.synchronization";
      };
    };
  }
]
