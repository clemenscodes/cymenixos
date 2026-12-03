{ cymenixos, ... }:
let
  inherit (cymenixos)
    type
    ;
  inherit (cymenixos.tree.ports.flavors.session.desktop.lock) screen;
  inherit (screen.dependencies) theme;
  marker_name = marker: marker.name;
  errors =
    structure_type: value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = structure_type;
        inherit value;
      }
    );
in
[
  {
    name = "the lock screen of a flavor is an option";
    outcome = screen.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the adapter of the lock screen needs an activation";
    outcome = screen.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the lock screen is a role of an account";
    outcome = map marker_name screen.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the lock screen has no entries";
    outcome = screen.entry;
    expectation = null;
  }
  {
    name = "the lock screen needs no setting of the port";
    outcome = errors screen.settings { };
    expectation = [ ];
  }
  {
    name = "the lock screen reads the theme of the appearance where the flavor has one";
    outcome = {
      inherit (theme) variant;
      inherit (theme.element.port) key;
    };
    expectation = {
      variant = "option";
      key = "flavors.(flavor).appearance.theme";
    };
  }
  {
    name = "the interface of the lock screen states the command that locks";
    outcome = errors screen.interface { command = "lock"; };
    expectation = [ ];
  }
  {
    name = "the interface of the lock screen without its command misses a field";
    outcome = errors screen.interface { };
    expectation = [ "field_absence" ];
  }
]
