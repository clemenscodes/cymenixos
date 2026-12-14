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
    name = "an application has no desktop entry and no class of its window by default";
    outcome = filling {
      type = application;
      value.command = "kitty";
    };
    expectation = {
      command = "kitty";
      desktop_entry = null;
      window_class = null;
    };
  }
  {
    name = "the class of the window of an application is a text";
    outcome = application_errors {
      command = "kitty";
      window_class = 1;
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an application of Linux states no media type, which its port states";
    outcome = application_errors {
      command = "kitty";
      media_types = [ "text/plain" ];
    };
    expectation = [ "field_excess" ];
  }
]
