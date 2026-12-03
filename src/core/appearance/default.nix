{ module_system }:
let
  inherit (builtins)
    concatMap
    listToAttrs
    replaceStrings
    ;
  inherit (module_system) adapter structure type;
  inherit (structure) field;
  mode = type.enumeration [
    "dark_mode"
    "light_mode"
  ];
  palette_colors = [
    "background"
    "foreground"
    "accent"
    "selection"
    "border"
    "shadow"
    "subtext"
    "highlight"
  ];
  state_colors = [
    "error"
    "success"
    "warning"
  ];
  terminal_colors = [
    "black"
    "red"
    "green"
    "yellow"
    "blue"
    "magenta"
    "cyan"
    "white"
  ];
  window_colors = [
    "focus"
    "rest"
  ];
  named_field = field_value: name: {
    inherit name;
    value = field_value;
  };
  named_fields =
    field_value: names: listToAttrs (map (named_field field_value) names);
  color = field type.text { };
  option_field = field_type: field (type.option field_type) { default = null; };
  option_color = option_field type.text;
  structure_field = nested_structure: field nested_structure { default = { }; };
  state_fields = named_fields color state_colors;
  states = structure "theme states" state_fields;
  terminal_color_fields = named_fields color terminal_colors;
  terminal_color_set = structure "terminal colors" terminal_color_fields;
  window_color_set = structure "terminal window colors" (
    named_fields color window_colors
  );
  terminal = structure "terminal palette" {
    regular_colors = field terminal_color_set { };
    bright_colors = field terminal_color_set { };
    borders = field window_color_set { };
    tabs = field window_color_set { };
    marks = field (type.list type.text) { };
  };
  palette_fields = named_fields color palette_colors;
  palette = structure "theme palette" (
    palette_fields
    // {
      states = field states { };
      terminal = field terminal { };
    }
  );
  font = structure "font" {
    family = field type.text { };
    size = field type.integer { };
    package = field type.derivation { };
  };
  font_settings = structure "font settings" {
    size = field type.integer { default = 12; };
  };
  font_exception = structure "font exception" {
    family = option_field type.text;
    size = option_field type.integer;
  };
  fonts_exception = structure "fonts exception" {
    text = structure_field font_exception;
    monospace = structure_field font_exception;
    symbols = structure_field font_exception;
  };
  cursor_exception = structure "cursor exception" {
    name = option_field type.text;
    size = option_field type.integer;
  };
  icons_exception = structure "icons exception" {
    name = option_field type.text;
  };
  state_exception_fields = named_fields option_color state_colors;
  states_exception = structure "theme states exception" state_exception_fields;
  terminal_colors_exception = structure "terminal colors exception" (
    named_fields option_color terminal_colors
  );
  window_colors_exception = structure "terminal window colors exception" (
    named_fields option_color window_colors
  );
  terminal_exception = structure "terminal palette exception" {
    regular_colors = structure_field terminal_colors_exception;
    bright_colors = structure_field terminal_colors_exception;
    borders = structure_field window_colors_exception;
    tabs = structure_field window_colors_exception;
    marks = option_field (type.list type.text);
  };
  palette_exception_fields = named_fields option_color palette_colors;
  palette_exception = structure "theme palette exception" (
    palette_exception_fields
    // {
      states = structure_field states_exception;
      terminal = structure_field terminal_exception;
    }
  );
  theme_exception = structure "theme exception" {
    name = option_field type.text;
    mode = option_field mode;
    palette = structure_field palette_exception;
  };
  exception = structure "appearance exception" {
    theme = structure_field theme_exception;
    cursor = structure_field cursor_exception;
    icons = structure_field icons_exception;
    fonts = structure_field fonts_exception;
  };
  placeholder = name: "@${name}@";
  terminal_groups = [
    {
      prefix = "regular";
      key = "regular_colors";
      names = terminal_colors;
    }
    {
      prefix = "bright";
      key = "bright_colors";
      names = terminal_colors;
    }
    {
      prefix = "border";
      key = "borders";
      names = window_colors;
    }
    {
      prefix = "tab";
      key = "tabs";
      names = window_colors;
    }
  ];
  group_placeholders =
    terminal_group:
    let
      group_placeholder = name: placeholder "${terminal_group.prefix}_${name}";
    in
    map group_placeholder terminal_group.names;
  terminal_placeholders = concatMap group_placeholders terminal_groups;
  palette_placeholders =
    map placeholder (palette_colors ++ state_colors) ++ terminal_placeholders;
  palette_values =
    palette:
    let
      palette_value = name: palette.${name};
      state_value = name: palette.states.${name};
      group_values =
        terminal_group:
        let
          group_colors = palette.terminal.${terminal_group.key};
          group_value = name: group_colors.${name};
        in
        map group_value terminal_group.names;
    in
    map palette_value palette_colors
    ++ map state_value state_colors
    ++ concatMap group_values terminal_groups;
  palette_text =
    palette: template:
    replaceStrings palette_placeholders (palette_values palette) template;
  font_adapter =
    {
      port,
      name,
      family,
      package,
    }:
    adapter {
      inherit port name;
      settings = structure name {
        package = field type.derivation { default = package; };
      };
      implementation =
        { node, settings, ... }:
        {
          interface = {
            inherit family;
            inherit (node) size;
            inherit (settings) package;
          };
        };
    };
in
{
  inherit mode palette_text font_adapter;
  structures = {
    inherit
      palette
      font
      font_settings
      exception
      ;
  };
}
