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
    outcome = locale.presence.name;
    expectation = "option";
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
]
