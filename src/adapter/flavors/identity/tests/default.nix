{ core }:
let
  inherit (core.module_system) type;
  locale = import ../locale { inherit core; };
  time_zone = import ../time_zone { inherit core; };
  console = import ../console { inherit core; };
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
