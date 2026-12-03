{ core }:
let
  inherit (core.applications.structures) application;
  inherit (core.module_system) filling type;
  browsers = {
    key = "flavors.(flavor).applications.browsers";
    entry = "browser";
  };
  player = {
    key = "flavors.(flavor).applications.media.player";
    entry = null;
  };
  dependencies = {
    browsers = {
      collection = type.option (type.collection browsers);
      entries = type.map (type.adapter browsers);
    };
    media.player = type.option (type.adapter player);
  };
  roles = core.applications.roles dependencies;
in
[
  {
    name = "a role with entries is named by its level and its placeholder";
    outcome = roles;
    expectation = [
      {
        name = "browsers";
        path = [ "browsers" ];
        placeholder = "browser";
      }
      {
        name = "media.player";
        path = [
          "media"
          "player"
        ];
        placeholder = null;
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
