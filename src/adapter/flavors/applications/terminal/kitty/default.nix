{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
  inherit (builtins)
    concatStringsSep
    elemAt
    filter
    genList
    length
    readFile
    replaceStrings
    ;
  inherit (packages) lib writeText;
  inherit (lib) optionalString take;
  inherit (structure) field option_field;
  inherit (ports) preferences;
  inherit (ports.flavors.session) shell;
  template = readFile ./foreign_code/kitty.conf;
  colors_template = readFile ./foreign_code/colors.conf;
  mark_template = readFile ./foreign_code/mark.conf;
  mark_capacity = 3;
  mark_lines =
    marks:
    let
      kitty_marks = take mark_capacity marks;
      mark_line =
        index:
        replaceStrings
          [ "@index@" "@mark@" ]
          [
            (toString (index + 1))
            (elemAt kitty_marks index)
          ]
          mark_template;
    in
    concatStringsSep "" (genList mark_line (length kitty_marks));
  colors_text =
    palette:
    let
      template =
        replaceStrings [ "@marks@" ] [ (mark_lines palette.terminal.marks) ]
          colors_template;
    in
    cymenixos.appearance.palette_text palette template;
  placeholders = [
    "@fonts@"
    "@theme@"
    "@remote_control@"
    "@options@"
    "@shell@"
  ];
  remote_control = structure "kitty remote control" {
    socket = field type.text { };
  };
  remote_control_lines =
    stated_remote_control:
    optionalString (stated_remote_control != null) ''
      allow_remote_control socket-only
      listen_on ${stated_remote_control.socket}
    '';
  presences = type.enumeration [
    "presence"
    "absence"
  ];
  configuration_settings = structure "kitty configuration" {
    reload = option_field presences;
  };
  opacity = structure "kitty background opacity" {
    adjustment = option_field presences;
  };
  background = structure "kitty background" {
    opacity = field opacity { default = { }; };
  };
  switch_values = {
    presence = "yes";
    absence = "no";
  };
  reload_values = {
    presence = "0.1";
    absence = "-1";
  };
  confirmation_values = {
    presence = "-1";
    absence = "0";
  };
  option_line =
    name: value_table: value:
    if value == null then null else "${name} ${value_table.${value}}\n";
  integer_line =
    name: value: if value == null then null else "${name} ${toString value}\n";
  line_presence = line: line != null;
in
adapter {
  port = ports.flavors.applications.terminal;
  name = "kitty";
  receivers = [
    preferences
    shell
  ];
  settings = structure "kitty" {
    package = field type.derivation { default = packages.kitty; };
    remote_control = option_field remote_control;
    shell = field type.text { default = "."; };
    configuration = field configuration_settings { default = { }; };
    background = field background { default = { }; };
    aliases = field (type.map type.text) { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      entries,
      ...
    }:
    let
      font_concern = cymenixos.concern {
        port = ports.flavors.appearance.fonts.monospace;
        interface = dependencies.fonts.monospace;
        exception = node.appearance.fonts.monospace;
        path = [
          "appearance"
          "fonts"
          "monospace"
        ];
      };
      font = font_concern.value;
      symbols_concern = cymenixos.concern {
        port = ports.flavors.appearance.fonts.symbols;
        interface = dependencies.fonts.symbols;
        exception = node.appearance.fonts.symbols;
        path = [
          "appearance"
          "fonts"
          "symbols"
        ];
      };
      symbols = symbols_concern.value;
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
      monospace_lines = optionalString (font != null) ''
        font_family ${font.family}
        font_size ${toString font.size}
      '';
      symbol_lines = optionalString (symbols != null) ''
        symbol_map U+1F300-U+1FAFF ${symbols.family}
      '';
      font_text = monospace_lines + symbol_lines;
      font_lines = optionalString (font_text != "") (font_text + "\n");
      theme_lines = optionalString (theme != null) (colors_text theme.palette);
      stated_lines = [
        (option_line "auto_reload_config" reload_values settings.configuration.reload)
        (option_line "confirm_os_window_close" confirmation_values
          node.confirmation.closing
        )
        (option_line "dynamic_background_opacity" switch_values
          settings.background.opacity.adjustment
        )
        (option_line "enable_audio_bell" switch_values node.bell.audio)
        (integer_line "scrollback_lines" node.scrollback.lines)
      ];
      option_lines = concatStringsSep "" (filter line_presence stated_lines);
      replacements = [
        font_lines
        theme_lines
        (remote_control_lines settings.remote_control)
        option_lines
        settings.shell
      ];
      configuration = writeText "kitty.conf" (
        replaceStrings placeholders replacements template
      );
    in
    {
      errors = font_concern.errors ++ symbols_concern.errors ++ theme_concern.errors;
      interface.default = node.default_terminal == entries.adapter;
      interface.application = {
        command = "kitty";
        desktop_entry = "kitty.desktop";
        window_class = "kitty";
      };
      contributions = [
        (contribution shell {
          inherit (settings) aliases;
          initialization.body.zsh = readFile ./foreign_code/initialization.zsh;
        })
        (contribution preferences {
          programs = [ settings.package ];
          files = [
            {
              path = ".config/kitty/kitty.conf";
              source = "${configuration}";
            }
          ];
        })
      ];
    };
}
