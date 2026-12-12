{ cymenixos, ... }:
let
  inherit (builtins) removeAttrs;
  inherit (cymenixos)
    filling
    type
    ;
  inherit (cymenixos.tree.ports.flavors.session.desktop.lock) screen;
  inherit (screen.dependencies) theme fonts region;
  filled_settings =
    removeAttrs
      (filling {
        type = screen.settings;
        value = { };
      })
      [
        "appearance"
        "region"
      ];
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
    name = "the lock screen states only the defaults of its program";
    outcome = filled_settings;
    expectation = {
      grace.milliseconds = 0;
      cursor = "presence";
      background.picture = "absence";
      clock = null;
      date = null;
      keyboard_layout = null;
      placeholder = {
        text = null;
        account_name = "absence";
      };
    };
  }
  {
    name = "a date of the lock screen takes its format and its size from the region and the font";
    outcome =
      (filling {
        type = screen.settings;
        value.date = { };
      }).date;
    expectation = {
      format = null;
      size = null;
    };
  }
  {
    name = "the lock screen reads the region where the flavor has one";
    outcome = {
      inherit (region) variant;
      inherit (region.element.port) key;
    };
    expectation = {
      variant = "option";
      key = "flavors.(flavor).region";
    };
  }
  {
    name = "the lock screen declines the region through its exception";
    outcome = errors screen.settings { region.presence = "absence"; };
    expectation = [ ];
  }
  {
    name = "a clock of the lock screen states its size in points, never a text";
    outcome = errors screen.settings { clock.size = "large"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the background of the lock screen is no picture or a random wallpaper";
    outcome = errors screen.settings { background.picture = "photo"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the lock screen reads the font of text where the flavor has one";
    outcome = {
      inherit (fonts.text) variant;
      inherit (fonts.text.element.port) key;
    };
    expectation = {
      variant = "option";
      key = "flavors.(flavor).appearance.fonts.text";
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
