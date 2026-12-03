{ cymenixos, ... }:
let
  inherit (builtins) mapAttrs;
  inherit (cymenixos)
    filling
    type
    ;
  inherit (cymenixos.tree.ports.flavors.session.desktop.lock) idle;
  marker_name = marker: marker.name;
  dependency_key = _: dependency: dependency.port.key;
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
    outcome = idle.presence.name;
    expectation = "option";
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
    name = "the idle timer locks through the login and its lock screen";
    outcome = mapAttrs dependency_key idle.dependencies;
    expectation = {
      login = "flavors.(flavor).session.login";
      screen = "flavors.(flavor).session.desktop.lock.screen";
    };
  }
  {
    name = "the idle timer waits fifty minutes by default";
    outcome = filled_settings.timeout.seconds;
    expectation = 3000;
  }
  {
    name = "the timeout of the idle timer counts seconds, never a text";
    outcome = errors { timeout.seconds = "long"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the timeout of the idle timer states nothing beside its seconds";
    outcome = errors { timeout.minutes = 5; };
    expectation = [ "field_excess" ];
  }
]
