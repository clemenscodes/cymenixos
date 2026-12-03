{ cymenixos, platform, ... }:
let
  inherit (cymenixos.tree) nodes;
  inherit (builtins) elemAt;
  inherit (cymenixos)
    filling
    type
    ;
  xkb = nodes."flavors/input/keyboard".adapters.xkb;
  keyboard =
    value:
    filling {
      type = xkb.port.settings;
      inherit value;
    };
  outcome = value: xkb.implementation { node = keyboard value; };
  contribution = value: elemAt (outcome value).contributions 0;
  variables = value: (contribution value).value.session.variables;
  german_keyboard = {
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
    outcome = (outcome german_keyboard).interface;
    expectation = german_keyboard;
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
    name = "xkb names the layout, the variant and the options for the session";
    outcome = variables german_keyboard;
    expectation = [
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
    name = "a layout without a variant and options names empty texts";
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
