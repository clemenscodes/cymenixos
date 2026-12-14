{ core }:
let
  inherit (core.applications.structures)
    application
    tool_interface
    sockets
    forwardings
    ;
  inherit (core.module_system) filling type;
  browsers.key = "flavors.(flavor).applications.browsers";
  players.key = "flavors.(flavor).applications.media.player";
  role = role_port: type.map (type.adapter role_port);
  dependencies = {
    browsers = role browsers;
    media.player = role players;
  };
  roles = core.applications.roles dependencies;
  variants =
    stated_type: value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = stated_type;
        inherit value;
      }
    );
in
[
  {
    name = "every role is named by its key below the applications";
    outcome = roles;
    expectation = [
      {
        name = "browsers";
        path = [ "browsers" ];
      }
      {
        name = "media.player";
        path = [
          "media"
          "player"
        ];
      }
    ];
  }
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
  {
    name = "a tool states whether it is the default one";
    outcome = variants tool_interface {
      application.command = "kitty";
      default_selection = true;
    };
    expectation = [ ];
  }
  {
    name = "a tool is not the default one unless it states it";
    outcome =
      (filling {
        type = tool_interface;
        value.application.command = "kitty";
      }).default_selection;
    expectation = false;
  }
  {
    name = "the application of a tool knows no class of a window";
    outcome = variants tool_interface {
      application = {
        command = "kitty";
        window_class = "kitty";
      };
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "the sockets of an application state where it serves and where remote sockets arrive";
    outcome = variants sockets {
      local_path = "gnupg/S.gpg-agent";
      forwarding_directory = "gnupg-remote";
    };
    expectation = [ ];
  }
  {
    name = "the sockets of an application without a forwarding directory miss a field";
    outcome = variants sockets { local_path = "gnupg/S.gpg-agent"; };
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
  {
    name = "a path below the home becomes the path of the home followed by it";
    outcome = core.applications.absolute_path "/home/alice" ".config/secrets/mail";
    expectation = "/home/alice/.config/secrets/mail";
  }
  {
    name = "an absolute path stays as it is";
    outcome = core.applications.absolute_path "/home/alice" "/run/secrets/mail";
    expectation = "/run/secrets/mail";
  }
]
