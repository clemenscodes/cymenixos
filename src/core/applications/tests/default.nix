{ core }:
let
  inherit (core.applications.structures) application;
  inherit (core.module_system) filling type;
in
[
  {
    name = "an application has no media type by default";
    outcome = filling {
      type = application;
      value.command = "kitty";
    };
    expectation = {
      command = "kitty";
      media_types = [ ];
    };
  }
  {
    name = "an application of the core knows no desktop entry";
    outcome = map (stated_error: stated_error.variant) (
      type.errors {
        type = application;
        value = {
          command = "kitty";
          desktop_entry = "kitty";
        };
      }
    );
    expectation = [ "field_excess" ];
  }
]
