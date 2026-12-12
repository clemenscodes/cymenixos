{ core, platform }:
let
  inherit (platform.structures.applications)
    application
    tool_interface
    sockets
    forwardings
    ;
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
    name =
      "an application has no desktop entry, no class of its window and no media type"
      + " by default";
    outcome = filling {
      type = application;
      value.command = "kitty";
    };
    expectation = {
      command = "kitty";
      desktop_entry = null;
      window_class = null;
      media_types = [ ];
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
  {
    name = "the sockets of an application state where it serves and where remote sockets arrive";
    outcome = map (stated_error: stated_error.variant) (
      type.errors {
        type = sockets;
        value = {
          local = "gnupg/S.gpg-agent";
          forwarding_directory = "gnupg-remote";
        };
      }
    );
    expectation = [ ];
  }
  {
    name = "the sockets of an application without a forwarding directory miss a field";
    outcome = map (stated_error: stated_error.variant) (
      type.errors {
        type = sockets;
        value.local = "gnupg/S.gpg-agent";
      }
    );
    expectation = [ "field_absence" ];
  }
  {
    name = "the forwardings of an application name no origin by default";
    outcome = filling {
      type = forwardings;
      value = { };
    };
    expectation.origins = [ ];
  }
]
