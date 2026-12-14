{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (builtins) concatStringsSep toJSON;
  inherit (packages) element-desktop lib writeText;
  inherit (lib) optional optionalAttrs;
  inherit (structure) field;
  inherit (ports.flavors.applications.chat) clients;
  chromium_command_line =
    cymenixos.tree.families."flavors/applications/chromium_runtime".command_line;
  inherit (ports.flavors.session) desktop;
  chromium_arguments =
    cymenixos.tree.families."flavors/applications/chromium_runtime".arguments;
  theme_name = "CymenixOS";
  theme_colors = palette: {
    accent-color = palette.accent;
    primary-color = palette.accent;
    warning-color = palette.states.error;
    alert-color = palette.states.warning;
    sidebar-color = palette.surface;
    roomlist-background-color = palette.background;
    roomlist-text-color = palette.foreground;
    roomlist-text-secondary-color = palette.subtext;
    roomlist-highlights-color = palette.selection;
    roomlist-separator-color = palette.border;
    timeline-background-color = palette.background;
    timeline-text-color = palette.foreground;
    timeline-text-secondary-color = palette.subtext;
    timeline-highlights-color = palette.highlight;
    reaction-row-button-selected-bg-color = palette.selection;
  };
  theme_configuration = theme: {
    default_theme = "custom-${theme_name}";
    setting_defaults.custom_themes = [
      {
        name = theme_name;
        is_dark = theme.mode == "dark_mode";
        colors = theme_colors theme.palette;
      }
    ];
  };
  region_configuration = region: {
    setting_defaults.language = region.language.tag;
  };
  configuration_path = ".config/Element/config.json";
  configuration_entry = configuration: {
    path = configuration_path;
    source = "${writeText "element-config.json" (toJSON configuration)}";
  };
  command = "element-desktop";
in
adapter {
  port = clients;
  name = "element";
  realizations = [
    "applications"
    "home"
  ];
  kernel_interfaces = [ "linux" ];
  dependencies = {
    desktop = type.option (type.adapter desktop);
    theme = type.option (type.adapter ports.flavors.appearance.theme);
    region = type.option (type.adapter ports.flavors.region);
  };
  settings = structure "element" {
    appearance = field cymenixos.appearance.structures.exception {
      default = { };
    };
    region = field (type.option cymenixos.region.structures.exception) {
      default = { };
    };
    package = field type.derivation { default = element-desktop; };
    command_line = field chromium_command_line { default = { }; };
  };
  implementation =
    {
      settings,
      dependencies,
      ...
    }:
    let
      inherit (settings.command_line) features;
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = settings.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      region_concern = cymenixos.concern {
        port = ports.flavors.region;
        interface = dependencies.region;
        exception = settings.region;
        path = [ "region" ];
      };
      theme = theme_concern.value;
      region = region_concern.value;
      dark_presence = theme != null && theme.mode == "dark_mode";
      theme_arguments = optional dark_presence "--force-dark-mode";
      arguments = settings.command_line.arguments ++ theme_arguments;
      theme_set = optionalAttrs (theme != null) (theme_configuration theme);
      region_set = optionalAttrs (region != null) (region_configuration region);
      setting_defaults =
        (theme_set.setting_defaults or { }) // (region_set.setting_defaults or { });
      configuration =
        theme_set
        // optionalAttrs (setting_defaults != { }) { inherit setting_defaults; };
      configuration_entries = optional (configuration != { }) (
        configuration_entry configuration
      );
      client_arguments = chromium_arguments {
        inherit (dependencies) desktop;
        inherit (features) activations deactivations;
        inherit arguments;
      };
      command_line_text = concatStringsSep " " client_arguments;
      package = settings.package.override { commandLineArgs = command_line_text; };
    in
    {
      errors = theme_concern.errors ++ region_concern.errors;
      interface.application = {
        inherit command;
        media_types = [
          "x-scheme-handler/element"
          "x-scheme-handler/io.element.desktop"
        ];
      };
      interface.realization = {
        applications = {
          inherit command;
          desktop_entry = "element-desktop.desktop";
        };
        home = [
          {
            programs = [ package ];
            files = configuration_entries;
            persistence.directories = [ ".config/Element" ];
          }
        ];
      };
    };
}
