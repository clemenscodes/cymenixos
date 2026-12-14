{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (builtins) readFile replaceStrings;
  inherit (packages) lib writeText;
  inherit (lib) optional;
  template = readFile ./foreign_code/btop.conf;
  palette_template = readFile ./foreign_code/palette.theme;
  default_theme_name = "Default";
  palette_theme_name = "palette.theme";
  placeholders = [
    "@color_theme@"
    "@keys@"
  ];
  key_lines = {
    vim_style = "vim_keys = True\n";
    standard_style = "vim_keys = False\n";
  };
  key_line = style: if style == null then "" else key_lines.${style};
  binding_style =
    keyboard: if keyboard == null then null else keyboard.bindings.style;
in
adapter {
  port = ports.flavors.applications.monitoring.resources;
  name = "btop";
  realizations = [
    "applications"
    "home"
  ];
  kernel_interfaces = [ "linux" ];
  settings = structure "btop" {
    package = structure.field type.derivation { default = packages.btop; };
  };
  implementation =
    {
      node,
      settings,
      entries,
      dependencies,
      ...
    }:
    let
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      theme = theme_concern.value;
      theme_presence = theme != null;
      theme_name = if theme_presence then palette_theme_name else default_theme_name;
      keyboard_concern = cymenixos.concern {
        port = ports.flavors.input.keyboard;
        interface = dependencies.keyboard;
        exception = node.input.keyboard;
        path = [
          "input"
          "keyboard"
        ];
      };
      style = binding_style keyboard_concern.value;
      replacements = [
        theme_name
        (key_line style)
      ];
      configuration_text = replaceStrings placeholders replacements template;
      configuration = writeText "btop.conf" configuration_text;
      command = "${settings.package}/bin/btop";
      configuration_entry = {
        path = ".config/btop/btop.conf";
        source = "${configuration}";
      };
      theme_file = writeText palette_theme_name (
        cymenixos.appearance.palette_text theme.palette palette_template
      );
      theme_entries = optional theme_presence {
        path = ".config/btop/themes/${palette_theme_name}";
        source = "${theme_file}";
      };
    in
    {
      errors = theme_concern.errors ++ keyboard_concern.errors;
      interface = {
        application = { inherit command; };
        default_selection = node.default_monitor == entries.adapter;
      };
      interface.realization = {
        applications = {
          inherit command;
          desktop_entry = "btop.desktop";
        };
        home = [
          {
            programs = [ settings.package ];
            files = [ configuration_entry ] ++ theme_entries;
          }
        ];
      };
    };
}
