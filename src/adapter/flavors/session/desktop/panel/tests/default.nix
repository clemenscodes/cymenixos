{ cymenixos, ... }:
let
  inherit (cymenixos)
    dependency
    table
    type
    ;
  inherit (cymenixos.tree.ports.flavors.session.desktop) panel;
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
        type = panel.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a flavor may leave out the panels";
    outcome = panel.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the adapter of a panel needs an activation";
    outcome = panel.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a panel is a role of an account";
    outcome = map marker_name panel.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a flavor selects its panels side by side as a list of adapters";
    outcome = {
      cardinality = panel.adapters.name;
      inherit (panel) entry;
    };
    expectation = {
      cardinality = "list";
      entry = null;
    };
  }
  {
    name = "a panel needs no setting of the port";
    outcome = errors { };
    expectation = [ ];
  }
  {
    name = "a setting of the port of a panel is unknown";
    outcome = errors { extra = 1; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a panel takes an exception of the appearance";
    outcome = errors { appearance.fonts.monospace.size = 14; };
    expectation = [ ];
  }
  {
    name = "every panel reads its appearance, the login and the mail where the flavor has them";
    outcome = table place_name option_key (dependency.places panel.dependencies);
    expectation = {
      theme = {
        variant = "option";
        key = "flavors.(flavor).appearance.theme";
      };
      icons = {
        variant = "option";
        key = "flavors.(flavor).appearance.icons";
      };
      "fonts.monospace" = {
        variant = "option";
        key = "flavors.(flavor).appearance.fonts.monospace";
      };
      login = {
        variant = "option";
        key = "flavors.(flavor).session.login";
      };
      "mail.synchronizers" = {
        variant = "map";
        key = "flavors.(flavor).applications.mail.synchronization";
      };
    };
  }
]
