{ core, platform }:
let
  inherit (platform.structures.applications) application tool_interface;
  inherit (core.module_system) filling type;
  application_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = application;
        inherit value;
      }
    );
  tool_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = tool_interface;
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
  {
    name = "a tool states whether it is the default one";
    outcome = tool_errors {
      application.command = "kitty";
      default = true;
    };
    expectation = [ ];
  }
  {
    name = "a tool is not the default one unless it states it";
    outcome =
      (filling {
        type = tool_interface;
        value.application.command = "kitty";
      }).default;
    expectation = false;
  }
]
