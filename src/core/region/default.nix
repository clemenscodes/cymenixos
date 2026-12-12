{ module_system }:
let
  inherit (builtins) listToAttrs;
  inherit (module_system) structure type;
  inherit (structure) field;
  presences = type.enumeration [
    "presence"
    "absence"
  ];
  hour_cycles = type.enumeration [
    "twelve_hour_cycle"
    "twenty_four_hour_cycle"
  ];
  format_names = [
    "time"
    "numerals"
    "currency"
    "measurement"
    "paper"
    "collation"
    "address"
    "telephone"
    "names"
  ];
  named_field = field_value: name: {
    inherit name;
    value = field_value;
  };
  named_fields =
    field_value: listToAttrs (map (named_field field_value) format_names);
  option_field = field_type: field (type.option field_type) { default = null; };
  text_option = option_field type.text;
  structure_field = nested_structure: field nested_structure { default = { }; };
  formats = structure "region formats" (named_fields (field type.text { }));
  format_settings = structure "region format settings" (named_fields text_option);
  patterns = structure "region clock patterns" {
    date = text_option;
    time = text_option;
  };
  clock = structure "region clock" {
    hour_cycle = option_field hour_cycles;
    patterns = structure_field patterns;
  };
  language_exception = structure "region language exception" {
    locale = text_option;
    tag = text_option;
    code = text_option;
  };
  exception = structure "region exception" {
    presence = option_field presences;
    language = structure_field language_exception;
    formats = structure_field format_settings;
    fallback_languages = option_field (type.list type.text);
    time_zone = text_option;
    clock = structure_field clock;
  };
  locale_exception = structure "locale exception" {
    presence = option_field presences;
    language_tag = text_option;
    formats = structure_field format_settings;
    paper = text_option;
  };
  time_zone_exception = structure "time zone exception" {
    presence = option_field presences;
    name = text_option;
  };
  hour_cycle_patterns = {
    twelve_hour_cycle = "%I:%M %p";
    twenty_four_hour_cycle = "%H:%M";
  };
  time_pattern =
    clock:
    if clock.patterns.time != null then
      clock.patterns.time
    else if clock.hour_cycle != null then
      hour_cycle_patterns.${clock.hour_cycle}
    else
      null;
in
{
  inherit hour_cycles time_pattern;
  structures = {
    inherit
      exception
      formats
      format_settings
      clock
      locale_exception
      time_zone_exception
      ;
  };
}
