{ cymenixos, platform, ... }:
let
  inherit (cymenixos.tree) nodes;
  inherit (builtins) elemAt removeAttrs;
  inherit (cymenixos)
    filling
    packages
    type
    ;
  xkb = nodes."flavors/input/keyboard".adapters.xkb;
  keyboard =
    value:
    filling {
      type = xkb.port.settings;
      inherit value;
    };
  xkb_settings = filling {
    type = xkb.settings;
    value = { };
  };
  outcome =
    value:
    xkb.implementation {
      node = keyboard value;
      settings = xkb_settings;
    };
  contribution = value: elemAt (outcome value).contributions 0;
  variables = value: (contribution value).value.session.variables;
  german_keyboard = {
    model = "pc105";
    layout = "de";
    variant = "nodeadkeys";
    options = [
      "ctrl:nocaps"
      "compose:ralt"
    ];
    repetition = {
      delay = 300;
      rate = 50;
    };
  };
  us_keyboard.layout = "us";
  german_contribution = contribution german_keyboard;
  fixture = import ../../../../tests/fixture { inherit cymenixos platform; };
  keyboard_flavor.input.keyboard = {
    adapter = "xkb";
    layout = "us";
  };
  german_layout.input.keyboard.layout = "de";
  keyboard_instance =
    arguments:
    fixture.instance (
      {
        flavor = keyboard_flavor;
        scope = "input";
        key = "keyboard";
      }
      // arguments
    );
  preferred_layout =
    user:
    (keyboard_instance {
      alice = german_layout;
      inherit user;
    }).interface.layout;
in
[
  {
    name = "xkb offers the keyboard of its port";
    outcome = removeAttrs (outcome german_keyboard).interface [
      "bindings"
      "registry"
    ];
    expectation = german_keyboard;
  }
  {
    name = "xkb offers the style of the key bindings of its port";
    outcome =
      (outcome (german_keyboard // { bindings.style = "vim_style"; }))
      .interface.bindings;
    expectation.style = "vim_style";
  }
  {
    name = "xkb offers no style of key bindings where its port states none";
    outcome = (outcome us_keyboard).interface.bindings;
    expectation.style = null;
  }
  {
    name = "xkb offers the directory of the registry of keyboard layouts of its package";
    outcome = (outcome us_keyboard).interface.registry.directory;
    expectation = "${packages.xkeyboard_config}/share/X11/xkb";
  }
  {
    name = "the interface of xkb conforms to the port of the keyboard";
    outcome = type.errors {
      type = xkb.port.interface;
      value = (outcome us_keyboard).interface;
    };
    expectation = [ ];
  }
  {
    name = "xkb names the model, the layout, the variant and the options for the session";
    outcome = variables german_keyboard;
    expectation = [
      {
        name = "XKB_DEFAULT_MODEL";
        value = "pc105";
      }
      {
        name = "XKB_DEFAULT_LAYOUT";
        value = "de";
      }
      {
        name = "XKB_DEFAULT_VARIANT";
        value = "nodeadkeys";
      }
      {
        name = "XKB_DEFAULT_OPTIONS";
        value = "ctrl:nocaps,compose:ralt";
      }
    ];
  }
  {
    name = "a layout without a model, a variant and options names no model and empty texts";
    outcome = variables us_keyboard;
    expectation = [
      {
        name = "XKB_DEFAULT_LAYOUT";
        value = "us";
      }
      {
        name = "XKB_DEFAULT_VARIANT";
        value = "";
      }
      {
        name = "XKB_DEFAULT_OPTIONS";
        value = "";
      }
    ];
  }
  {
    name = "the contribution of xkb conforms to the home of its user";
    outcome = type.errors {
      type = german_contribution.receiver.reception.structure;
      inherit (german_contribution) value;
    };
    expectation = [ ];
  }
  {
    name = "a machine with xkb as the keyboard of alice and bob assembles";
    outcome = (keyboard_instance { }).errors;
    expectation = [ ];
  }
  {
    name = "the layout alice prefers wins, and bob keeps that of the flavor";
    outcome = {
      alice = preferred_layout "alice";
      bob = preferred_layout "bob";
    };
    expectation = {
      alice = "de";
      bob = "us";
    };
  }
]
