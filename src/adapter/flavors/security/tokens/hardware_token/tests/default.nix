{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  token = import ../. { inherit cymenixos; };
  inherit
    (cymenixos.tree.ports.flavors.security.tokens.hardware_token.dependencies)
    notifications
    panels
    ;
  marker_name = marker: marker.name;
in
[
  {
    name = "a hardware token is an option of its flavor";
    outcome = token.presence.name;
    expectation = "option";
  }
  {
    name = "a flavor selects its hardware tokens side by side as a list of adapters";
    outcome = {
      cardinality = token.adapters.name;
      inherit (token) entry;
    };
    expectation = {
      cardinality = "list";
      entry = null;
    };
  }
  {
    name = "a hardware token costs an activation";
    outcome = token.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a hardware token belongs to the machine";
    outcome = map marker_name token.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a hardware token depends on the notifications of every user";
    outcome = {
      inherit (notifications) variant;
      inherit (notifications.element.port) key;
    };
    expectation = {
      variant = "map";
      key = "flavors.(flavor).session.desktop.notifications";
    };
  }
  {
    name = "a hardware token depends on the panels of every user";
    outcome = {
      inherit (panels) variant;
      inherit (panels.element.port) key;
    };
    expectation = {
      variant = "map";
      key = "flavors.(flavor).session.desktop.panel";
    };
  }
  {
    name = "a hardware token states no module of pkcs11 by default";
    outcome = filling {
      type = token.interface;
      value = { };
    };
    expectation.pkcs11_module = null;
  }
  {
    name = "a hardware token states the path of its module of pkcs11";
    outcome = type.errors {
      type = token.interface;
      value.pkcs11_module = "/lib/libykcs11.so";
    };
    expectation = [ ];
  }
  {
    name = "a hardware token follows the notifications of its users unless it states them";
    outcome = filling {
      type = token.settings;
      value = { };
    };
    expectation.notifications = null;
  }
  {
    name = "a hardware token states the presence or the absence of its notifications";
    outcome =
      map
        (
          notifications:
          type.errors {
            type = token.settings;
            value = { inherit notifications; };
          }
        )
        [
          "presence"
          "absence"
        ];
    expectation = [
      [ ]
      [ ]
    ];
  }
  {
    name = "a hardware token refuses notifications beside presence and absence";
    outcome = map (settings_error: settings_error.variant) (
      type.errors {
        type = token.settings;
        value.notifications = "desktop";
      }
    );
    expectation = [ "type_mismatch" ];
  }
]
