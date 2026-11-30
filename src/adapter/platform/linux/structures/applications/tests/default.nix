{ core, platform }:
let
  inherit (platform.structures.applications) application;
  inherit (core.module_system) filling type;
  application_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = application;
        inherit value;
      }
    );
in
[
  {
    name = "an application that states its command conforms";
    outcome = application_errors { command = "kitty"; };
    expectation = [ ];
  }
  {
    name = "an application without a command misses a field";
    outcome = application_errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "an application has no desktop entry and no media type by default";
    outcome = filling {
      type = application;
      value.command = "kitty";
    };
    expectation = {
      command = "kitty";
      desktop_entry = null;
      media_types = [ ];
    };
  }
]
