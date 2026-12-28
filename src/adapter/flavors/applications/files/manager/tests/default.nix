{ cymenixos }:
let
  inherit (cymenixos) filling type;
  inherit (builtins) attrNames;
  inherit (cymenixos.tree.ports.flavors.applications.files) manager;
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
    value.application.command = "files";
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
    outcome = manager.adapters.name;
    expectation = "list";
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
    name = "every manager of files is one of a list of adapters";
    outcome = manager.adapters.name;
    expectation = "list";
  }
  {
    name = "the managers of files name no default manager by default";
    outcome =
      (filling {
        type = manager.settings;
        value = { };
      }).default_manager;
    expectation = null;
  }
  {
    name = "an application of the manager that states its command conforms";
    outcome = errors { application.command = "files"; };
    expectation = [ ];
  }
  {
    name = "an application of the manager without its command misses a field";
    outcome = errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "an application of the manager knows no desktop entry";
    outcome = errors {
      application = {
        command = "yazi";
        desktop_entry = "yazi.desktop";
      };
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "an application of the manager opens no media type by default";
    outcome = interface.application.media_types;
    expectation = [ ];
  }
  {
    name = "the manager reads the directories and the theme of the account";
    outcome = attrNames manager.dependencies;
    expectation = [
      "directories"
      "theme"
    ];
  }
  {
    name = "the manager has no shortcuts by default";
    outcome = settings.shortcuts;
    expectation = { };
  }
  {
    name = "the manager retains the listing, the deletion and the shell of a manager by default";
    outcome = {
      inherit (settings) listing deletion shell;
    };
    expectation = {
      listing = {
        hidden_files = false;
        link_targets = true;
      };
      deletion = "trash";
      shell.binding = null;
    };
  }
  {
    name = "a deletion is a deletion the port knows";
    outcome = settings_errors { deletion = "shredding"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a shortcut names its directory by a text, never a number";
    outcome = settings_errors { shortcuts.D = 7; };
    expectation = [ "type_mismatch" ];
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
