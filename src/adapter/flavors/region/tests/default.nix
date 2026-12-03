{ cymenixos, ... }:
let
  inherit (builtins) removeAttrs;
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
  formats = {
    time = "de_DE.UTF-8";
    numerals = "de_DE.UTF-8";
    currency = "de_DE.UTF-8";
    measurement = "de_DE.UTF-8";
    paper = "de_DE.UTF-8";
  };
in
[
  {
    name = "the region of a flavor is an option";
    outcome = region.presence.name;
    expectation = "option";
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
    name = "a region states no format and no time zone by default";
    outcome = {
      inherit (filled_settings) formats time_zone;
    };
    expectation = {
      formats = {
        time = null;
        numerals = null;
        currency = null;
        measurement = null;
        paper = null;
      };
      time_zone = null;
    };
  }
  {
    name = "a region without its language misses a field";
    outcome = errors region.settings { time_zone = "Europe/Berlin"; };
    expectation = [ "field_absence" ];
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
      };
      inherit formats;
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
      };
      formats = removeAttrs formats [ "paper" ];
      time_zone = "Europe/Berlin";
    };
    expectation = [ "field_absence" ];
  }
]
