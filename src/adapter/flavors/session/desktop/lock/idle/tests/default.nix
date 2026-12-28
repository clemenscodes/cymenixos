{ cymenixos, ... }:
let
  inherit (cymenixos)
    dependency
    filling
    table
    type
    ;
  inherit (cymenixos.tree.ports.flavors.session.desktop.lock) idle;
  marker_name = marker: marker.name;
  location_name = location: location.name;
  location_key = location: {
    inherit (location.type) variant;
    inherit ((location.type.element or location.type).port) key;
  };
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = idle.settings;
        inherit value;
      }
    );
  filled_settings = filling {
    type = idle.settings;
    value = { };
  };
in
[
  {
    name = "the idle timer of a flavor is an option";
    outcome = idle.adapters.name;
    expectation = "optional";
  }
  {
    name = "a change of the adapter of the idle timer needs an activation";
    outcome = idle.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the idle timer is a role of an account";
    outcome = map marker_name idle.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the idle timer has no entries";
    outcome = idle.entry;
    expectation = null;
  }
  {
    name =
      "the idle timer locks through the login and its lock screen, "
      + "switches the display through the desktop, warns through the notifications "
      + "and dims through the backlight";
    outcome = table location_name location_key (
      dependency.locations idle.dependencies
    );
    expectation = {
      login = {
        variant = "option";
        key = "flavors.(flavor).session.login";
      };
      screen = {
        variant = "option";
        key = "flavors.(flavor).session.desktop.lock.screen";
      };
      desktop = {
        variant = "option";
        key = "flavors.(flavor).session.desktop";
      };
      notifications = {
        variant = "option";
        key = "flavors.(flavor).session.desktop.notifications";
      };
      panels = {
        variant = "map";
        key = "flavors.(flavor).session.desktop.panel";
      };
      backlight = {
        variant = "option";
        key = "flavors.(flavor).display.backlight";
      };
    };
  }
  {
    name = "the idle timer states no stage and no lock before sleep by default";
    outcome = filled_settings;
    expectation = {
      stages = {
        dimming = null;
        lock = null;
        display = null;
        suspension = null;
      };
      sleep.lock = false;
    };
  }
  {
    name = "a stage of the idle timer waits a duration, never a count of seconds";
    outcome = errors { stages.lock.delay = 3000; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a stage of the idle timer states its delay";
    outcome = errors { stages.display = { }; };
    expectation = [ "field_absence" ];
  }
  {
    name = "the dimming of the idle timer states its reduction";
    outcome = errors { stages.dimming.delay.milliseconds = 60000; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a warning of the idle timer states its delay and its message";
    outcome = errors {
      stages.lock = {
        delay.milliseconds = 60000;
        warning.delay.milliseconds = 30000;
      };
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "the suspension of the idle timer ignores a player by default";
    outcome =
      (filling {
        type = idle.settings;
        value.stages.suspension.delay.milliseconds = 60000;
      }).stages.suspension.playback_exception;
    expectation = false;
  }
  {
    name = "the idle timer has no timeout beside its stages";
    outcome = errors { timeout.seconds = 3000; };
    expectation = [ "field_excess" ];
  }
]
