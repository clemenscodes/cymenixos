{ core }:
let
  inherit (core.applications.structures) application;
  inherit (core.module_system) filling type;
  browsers.key = "flavors.(flavor).applications.browsers";
  players.key = "flavors.(flavor).applications.media.player";
  role = role_port: type.map (type.adapter role_port);
  dependencies = {
    browsers = role browsers;
    media.player = role players;
  };
  roles = core.applications.roles dependencies;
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
]
