{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  locale = import ../locale { inherit cymenixos; };
  time_zone = import ../time_zone { inherit cymenixos; };
  console = import ../console { inherit cymenixos; };
  error_paths =
    structure: value:
    map (settings_error: settings_error.path) (
      type.errors {
        type = structure;
        inherit value;
      }
    );
in
[
  {
    name = "a locale names its language tag";
    outcome = error_paths locale.settings { };
    expectation = [ [ "language_tag" ] ];
  }
  {
    name = "a time zone names its zone";
    outcome = error_paths time_zone.settings { };
    expectation = [ [ "name" ] ];
  }
  {
    name = "the keyboard of a console names its layout";
    outcome = error_paths console.settings { keyboard = { }; };
    expectation = [
      [
        "keyboard"
        "layout"
      ]
    ];
  }
]
