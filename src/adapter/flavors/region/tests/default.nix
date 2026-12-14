{ cymenixos, ... }:
let
  inherit (builtins) mapAttrs removeAttrs;
  inherit (cymenixos)
    filling
    type
    ;
  region = import ../. { inherit cymenixos; };
  error_variant = stated_error: stated_error.variant;
  errors =
    structure: value:
    map error_variant (
      type.errors {
        type = structure;
        inherit value;
      }
    );
  marker_name = marker: marker.name;
  filled_settings = filling {
    type = region.settings;
    value.language = "en_US.UTF-8";
  };
  clock = {
    hour_cycle = "twelve_hour_cycle";
    patterns = {
      date = "%m/%d/%Y";
      time = "%I:%M %p";
    };
  };
  formats = {
    time = "de_DE.UTF-8";
    numerals = "de_DE.UTF-8";
    currency = "de_DE.UTF-8";
    measurement = "de_DE.UTF-8";
    paper = "de_DE.UTF-8";
    collation = "de_DE.UTF-8";
    address = "de_DE.UTF-8";
    telephone = "de_DE.UTF-8";
    names = "de_DE.UTF-8";
  };
in
[
  {
    name = "the region of a flavor is an option";
    outcome = region.adapters.name;
    expectation = "optional";
  }
  {
    name = "replacing the adapter of the region costs an activation";
    outcome = region.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the region is a role of a user";
    outcome = map marker_name region.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a region states no format, no fallback language and no time zone by default";
    outcome = {
      inherit (filled_settings) formats fallback_languages time_zone;
    };
    expectation = {
      formats = {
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
      fallback_languages = [ ];
      time_zone = null;
    };
  }
  {
    name = "a region states no language by default, so it follows the locale of the machine";
    outcome =
      (filling {
        type = region.settings;
        value = { };
      }).language;
    expectation = null;
  }
  {
    name = "a region states no clock by default";
    outcome = filled_settings.clock;
    expectation = {
      hour_cycle = null;
      patterns = {
        date = null;
        time = null;
      };
    };
  }
  {
    name = "the cycle of the hours of a region is a cycle, never a number";
    outcome = errors region.settings { clock.hour_cycle = 24; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the region depends on the locale and the time zone of the machine, both optional";
    outcome = mapAttrs (_: dependency: dependency.variant) region.dependencies;
    expectation = {
      locale = "option";
      time_zone = "option";
    };
  }
  {
    name = "a format of a region is the tag of a locale";
    outcome = errors region.settings {
      language = "en_US.UTF-8";
      formats.time = "de_DE.UTF-8";
    };
    expectation = [ ];
  }
  {
    name = "a format the region does not know is refused";
    outcome = errors region.settings {
      language = "en_US.UTF-8";
      formats.colors = "de_DE.UTF-8";
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "the interface of a region states every format";
    outcome = errors region.interface {
      language = {
        locale = "en_US.UTF-8";
        tag = "en-US";
        code = "en";
      };
      inherit formats clock;
      fallback_languages = [ ];
      time_zone = null;
    };
    expectation = [ ];
  }
  {
    name = "the interface of a region without a format misses a field";
    outcome = errors region.interface {
      language = {
        locale = "en_US.UTF-8";
        tag = "en-US";
        code = "en";
      };
      formats = removeAttrs formats [ "paper" ];
      inherit clock;
      fallback_languages = [ ];
      time_zone = "Europe/Berlin";
    };
    expectation = [ "field_absence" ];
  }
]
