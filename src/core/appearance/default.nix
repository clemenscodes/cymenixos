{ module_system }:
let
  inherit (builtins) listToAttrs replaceStrings;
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
  palette_fields = named_fields color palette_colors;
  palette = structure "theme palette" (
    palette_fields // { states = field states { }; }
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
  state_exception_fields = named_fields option_color state_colors;
  states_exception = structure "theme states exception" state_exception_fields;
  palette_exception_fields = named_fields option_color palette_colors;
  palette_exception = structure "theme palette exception" (
    palette_exception_fields // { states = structure_field states_exception; }
  );
  theme_exception = structure "theme exception" {
    name = option_field type.text;
    mode = option_field mode;
    palette = structure_field palette_exception;
  };
  exception = structure "appearance exception" {
    theme = structure_field theme_exception;
    cursor = structure_field cursor_exception;
    fonts = structure_field fonts_exception;
  };
  palette_placeholders = [
    "@background@"
    "@foreground@"
    "@accent@"
    "@selection@"
    "@border@"
    "@shadow@"
    "@subtext@"
    "@highlight@"
    "@error@"
    "@success@"
    "@warning@"
  ];
  palette_values = palette: [
    palette.background
    palette.foreground
    palette.accent
    palette.selection
    palette.border
    palette.shadow
    palette.subtext
    palette.highlight
    palette.states.error
    palette.states.success
    palette.states.warning
  ];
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
