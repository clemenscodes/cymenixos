{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  locale = import ../. { inherit cymenixos; };
  errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = locale.settings;
        inherit value;
      }
    );
in
[
  {
    name = "the locale is an option of the flavor";
    outcome = locale.adapters.name;
    expectation = "optional";
  }
  {
    name = "replacing the locale costs an activation";
    outcome = locale.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a language tag that is text conforms";
    outcome = errors { language_tag = "de_DE.UTF-8"; };
    expectation = [ ];
  }
  {
    name = "a locale without its language tag misses a field";
    outcome = errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "a language tag that is a list is no text";
    outcome = errors { language_tag = [ "de_DE.UTF-8" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting the locale does not declare is refused";
    outcome = errors {
      language_tag = "de_DE.UTF-8";
      region = "DE";
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "a locale states no format by default, so every format follows the language";
    outcome =
      (cymenixos.filling {
        type = locale.settings;
        value.language_tag = "de_DE.UTF-8";
      }).formats;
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
    name = "a format of the locale is the tag of a locale";
    outcome = errors {
      language_tag = "en_US.UTF-8";
      formats.time = "de_DE.UTF-8";
    };
    expectation = [ ];
  }
  {
    name = "the interface of the locale names every format and its paper";
    outcome = map (entry: entry.variant) (
      type.errors {
        type = locale.interface;
        value = {
          language_tag = "de_DE.UTF-8";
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
          paper = "a4";
        };
      }
    );
    expectation = [ ];
  }
  {
    name = "the interface of the locale knows no variable of a session, which Linux reads";
    outcome = map (entry: entry.variant) (
      type.errors {
        type = locale.interface;
        value = {
          language_tag = "de_DE.UTF-8";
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
          paper = "a4";
          session_variables = [ ];
        };
      }
    );
    expectation = [ "field_excess" ];
  }
]
