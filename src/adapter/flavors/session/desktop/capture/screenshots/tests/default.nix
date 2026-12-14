{ cymenixos, ... }:
let
  inherit (builtins) removeAttrs;
  inherit (cymenixos)
    filling
    type
    ;
  inherit (cymenixos.tree.ports.flavors.session.desktop.capture) screenshots;
  inherit (screenshots.dependencies) theme;
  grim =
    cymenixos.tree.nodes."flavors/session/desktop/capture/screenshots".adapters.grim;
  inherit (grim.dependencies) directories;
  marker_name = marker: marker.name;
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = screenshots.settings;
        inherit value;
      }
    );
  appearance_settings = filling {
    type = screenshots.settings;
    value = { };
  };
  filled_settings = removeAttrs appearance_settings [ "appearance" ];
in
[
  {
    name = "a tool of screenshots reads the theme of the appearance where the flavor has one";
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
    name = "a tool of screenshots states no exception of the theme by default";
    outcome = appearance_settings.appearance.theme.name;
    expectation = null;
  }
  {
    name = "a tool of screenshots may decline the theme of the flavor";
    outcome = errors { appearance.theme = null; };
    expectation = [ ];
  }
  {
    name = "a flavor may leave out the tools of screenshots";
    outcome = screenshots.adapters.name;
    expectation = "list";
  }
  {
    name = "a change of the adapter of a tool of screenshots needs an activation";
    outcome = screenshots.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a tool of screenshots is a role of an account";
    outcome = map marker_name screenshots.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a flavor selects its tools of screenshots side by side as a list of adapters";
    outcome = {
      cardinality = screenshots.adapters.name;
      inherit (screenshots) entry;
    };
    expectation = {
      cardinality = "list";
      entry = null;
    };
  }
  {
    name = "a tool of screenshots needs no setting of the port";
    outcome = errors { };
    expectation = [ ];
  }
  {
    name = "a tool of screenshots binds no chord, names its files and copies nothing";
    outcome = filled_settings;
    expectation = {
      chords = {
        area = null;
        display = null;
      };
      file = {
        name = null;
        format = "png";
      };
      clipboard = {
        area = false;
        display = false;
      };
    };
  }
  {
    name = "a chord, a pattern of names, a format and a copy of a tool of screenshots conform";
    outcome = errors {
      chords.area = {
        modifiers = [ "SUPER" ];
        key = "S";
      };
      file = {
        name = "%s";
        format = "jpeg";
      };
      clipboard.area = true;
    };
    expectation = [ ];
  }
  {
    name = "a format of a screenshot that no tool writes is no setting";
    outcome = errors { file.format = "gif"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting of the port of a tool of screenshots is unknown";
    outcome = errors { extra = 1; };
    expectation = [ "field_excess" ];
  }
  {
    name = "grim requires the directories of the account, which the port leaves optional";
    outcome = {
      inherit (directories) variant;
      inherit (directories.port) key;
    };
    expectation = {
      variant = "adapter";
      key = "flavors.(flavor).applications.files.directories";
    };
  }
]
