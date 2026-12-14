{ core }:
let
  inherit (core.region) hour_cycles structures time_pattern;
  inherit (core.module_system) filling type;
  error_variant = stated_error: stated_error.variant;
  errors =
    structure: value:
    map error_variant (
      type.errors {
        type = structure;
        inherit value;
      }
    );
  exception_errors = errors structures.exception;
  empty_exception = filling {
    type = structures.exception;
    value = { };
  };
in
[
  {
    name = "an exception of the region leaves every field out by default";
    outcome = {
      inherit (empty_exception) time_zone fallback_languages;
      inherit (empty_exception.clock) hour_cycle patterns;
      inherit (empty_exception.language) tag;
    };
    expectation = {
      time_zone = null;
      fallback_languages = null;
      hour_cycle = null;
      patterns = {
        date = null;
        time = null;
      };
      tag = null;
    };
  }
  {
    name = "an exception states the language of one program alone";
    outcome = exception_errors { language.locale = "en_US.UTF-8"; };
    expectation = [ ];
  }
  {
    name = "an exception knows no field presence, since a declined region is null";
    outcome = exception_errors { presence = "absence"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "an exception states the cycle of the hours of the clock";
    outcome = exception_errors { clock.hour_cycle = "twelve_hour_cycle"; };
    expectation = [ ];
  }
  {
    name = "the cycle of the hours is a cycle, never a bare number";
    outcome = errors hour_cycles "24";
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an exception names no format the region does not know";
    outcome = exception_errors { formats.weather = "de_DE.UTF-8"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a clock states no cycle and no pattern by default";
    outcome = filling {
      type = structures.clock;
      value = { };
    };
    expectation = {
      hour_cycle = null;
      patterns = {
        date = null;
        time = null;
      };
    };
  }
  {
    name = "the settings of the formats leave every format out by default";
    outcome = filling {
      type = structures.format_settings;
      value = { };
    };
    expectation = {
      time = null;
      numerals = null;
      currency = null;
      measurement = null;
      paper = null;
      collation = null;
      address = null;
      telephone = null;
      names = null;
    };
  }
  {
    name = "the formats an interface offers name a locale for every format";
    outcome = errors structures.formats { time = "de_DE.UTF-8"; };
    expectation = [
      "field_absence"
      "field_absence"
      "field_absence"
      "field_absence"
      "field_absence"
      "field_absence"
      "field_absence"
      "field_absence"
    ];
  }
  {
    name = "an exception of the locale leaves every field out by default";
    outcome =
      let
        filled = filling {
          type = structures.locale_exception;
          value = { };
        };
      in
      {
        inherit (filled) language_tag paper;
        time_format = filled.formats.time;
      };
    expectation = {
      language_tag = null;
      paper = null;
      time_format = null;
    };
  }
  {
    name = "an exception of the locale or the time zone knows no field presence";
    outcome =
      map (structure_value: errors structure_value { presence = "absence"; })
        [
          structures.locale_exception
          structures.time_zone_exception
        ];
    expectation = [
      [ "field_excess" ]
      [ "field_excess" ]
    ];
  }
  {
    name = "the time pattern of a clock is its pattern, else the pattern of its cycle";
    outcome = {
      pattern = time_pattern {
        hour_cycle = "twelve_hour_cycle";
        patterns.time = "%T";
      };
      twelve = time_pattern {
        hour_cycle = "twelve_hour_cycle";
        patterns.time = null;
      };
      twenty_four = time_pattern {
        hour_cycle = "twenty_four_hour_cycle";
        patterns.time = null;
      };
      locale = time_pattern {
        hour_cycle = null;
        patterns.time = null;
      };
    };
    expectation = {
      pattern = "%T";
      twelve = "%I:%M %p";
      twenty_four = "%H:%M";
      locale = null;
    };
  }
]
