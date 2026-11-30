{ core, platform }:
let
  inherit (core.module_system) filling type;
  manager = platform.tree.ports.flavors.applications.files.manager;
  errors =
    value:
    map (interface_error: interface_error.variant) (
      type.errors {
        type = manager.interface;
        inherit value;
      }
    );
  interface = filling {
    type = manager.interface;
    value.command = "files";
  };
  settings = filling {
    type = manager.settings;
    value = { };
  };
  settings_errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = manager.settings;
        inherit value;
      }
    );
  marker_name = marker: marker.name;
in
[
  {
    name = "the manager of files of a flavor is an option";
    outcome = manager.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the manager of files needs an activation";
    outcome = manager.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the manager of files belongs to an account";
    outcome = map marker_name manager.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the manager of files has no entry";
    outcome = manager.entry;
    expectation = null;
  }
  {
    name = "an application of the manager that states its command conforms";
    outcome = errors { command = "files"; };
    expectation = [ ];
  }
  {
    name = "an application of the manager without its command misses a field";
    outcome = errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "an application of the manager has no desktop entry by default";
    outcome = interface.desktop_entry;
    expectation = null;
  }
  {
    name = "an application of the manager opens no media type by default";
    outcome = interface.media_types;
    expectation = [ ];
  }
  {
    name = "the manager states no exception of the appearance by default";
    outcome = settings.appearance.theme.name;
    expectation = null;
  }
  {
    name = "an exception of the theme of the manager names no file of a program";
    outcome = settings_errors {
      appearance.theme.files.yazi = "/nix/store/theme";
    };
    expectation = [ "field_excess" ];
  }
]
