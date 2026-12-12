{ module_system }:
let
  inherit (module_system) structure type;
  inherit (structure) field;
  presences = type.enumeration [
    "presence"
    "absence"
  ];
  option_field = field_type: field (type.option field_type) { default = null; };
  text_option = option_field type.text;
  integer_option = option_field type.integer;
  structure_field = nested_structure: field nested_structure { default = { }; };
  presence = option_field presences;
  repetition_exception = structure "keyboard repetition exception" {
    delay = integer_option;
    rate = integer_option;
  };
  binding_styles = type.enumeration [
    "vim_style"
    "standard_style"
  ];
  bindings = structure "keyboard bindings" {
    style = option_field binding_styles;
  };
  keyboard_exception = structure "keyboard exception" {
    inherit presence;
    model = text_option;
    layout = text_option;
    variant = text_option;
    options = option_field (type.list type.text);
    repetition = structure_field repetition_exception;
    bindings = structure_field bindings;
  };
  pointer_exception = structure "pointer exception" {
    inherit presence;
    acceleration = option_field (
      type.enumeration [
        "adaptive_profile"
        "flat_profile"
      ]
    );
    scrolling = option_field (
      type.enumeration [
        "natural_scrolling"
        "traditional_scrolling"
      ]
    );
  };
  exception = structure "input exception" {
    keyboard = structure_field keyboard_exception;
    pointer = structure_field pointer_exception;
  };
in
{
  structures = { inherit bindings exception; };
}
