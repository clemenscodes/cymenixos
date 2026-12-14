{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    elemAt
    head
    map
    match
    parseDrvName
    ;
  inherit (cymenixos) filling type;
  adapter = cymenixos.tree.nodes."flavors/identity/console".adapters.kbd;
  settings_for =
    value:
    filling {
      type = adapter.settings;
      inherit value;
    };
  exception =
    value:
    filling {
      type = adapter.port.settings;
      value.keyboard = value;
    };
  flavor_keyboard = {
    model = null;
    layout = "de";
    variant = null;
    options = [ "ctrl:nocaps" ];
    repetition = null;
  };
  keyboard_outcome =
    catalog: keyboard: value:
    adapter.implementation {
      settings = settings_for { layout_catalog = catalog; };
      node = exception value;
      dependencies.keyboard = if keyboard == null then { } else { alice = keyboard; };
    };
  described_outcome = catalog: keyboard_outcome catalog flavor_keyboard;
  terminating_keyboard.options = [ "terminate:ctrl_alt_bksp" ];
  error_variants = map (entry: entry.variant);
  outcome = catalog: described_outcome catalog { };
  keymap_arguments =
    keyboard: value:
    (describe_invocation (
      elemAt
        (head (keyboard_outcome "kbd" keyboard value).interface.realization.services)
        .phases.start
        0
    )).arguments;
  declined_outcome = keyboard_outcome "kbd" flavor_keyboard null;
  bare_outcome = keyboard_outcome "kbd" null { };
  realization_value =
    stated_outcome: channel: head stated_outcome.interface.realization.${channel};
  offered_value = catalog: realization_value (outcome catalog);
  describe_invocation = invocation: {
    program = baseNameOf invocation.program;
    arguments = map (argument: argument.text) invocation.arguments;
  };
  settings_errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
  xkb_start_invocation = elemAt (offered_value "xkb" "services").phases.start 0;
  xkb_start_arguments = (describe_invocation xkb_start_invocation).arguments;
in
[
  {
    name = "the layout of the console comes from kbd by default";
    outcome = (settings_for { }).layout_catalog;
    expectation = "kbd";
  }
  {
    name = "a layout catalog of xkb conforms";
    outcome = settings_errors { layout_catalog = "xkb"; };
    expectation = [ ];
  }
  {
    name = "a layout catalog of a third kind is no catalog";
    outcome = settings_errors { layout_catalog = "console_setup"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the console offers its realization in four channels";
    outcome = attrNames (outcome "kbd").interface.realization;
    expectation = [
      "authentication"
      "early"
      "root"
      "services"
    ];
  }
  {
    name = "the init loads the layout of kbd with loadkeys";
    outcome = map describe_invocation (offered_value "kbd" "services").phases.start;
    expectation = [
      {
        program = "loadkeys";
        arguments = [ "de" ];
      }
    ];
  }
  {
    name = "the initramfs loads the layout in its phase console with loadkeys";
    outcome = map describe_invocation (offered_value "kbd" "early").phases.console;
    expectation = [
      {
        program = "loadkeys";
        arguments = [ "de" ];
      }
    ];
  }
  {
    name = "the keymap of xkb is the console keymap of the translation";
    outcome = match "[a-z0-9]+-xkb-console-keymap" (
      baseNameOf (elemAt xkb_start_arguments 1)
    );
    expectation = [ ];
  }
  {
    name = "the initramfs contains the console keymap of xkb, which it loads before the store";
    outcome = {
      xkb =
        (offered_value "xkb" "early").contents == [ (elemAt xkb_start_arguments 1) ];
      kbd = (offered_value "kbd" "early").contents;
    };
    expectation = {
      xkb = true;
      kbd = [ ];
    };
  }
  {
    name = "the console keymap of xkb has the flag of unicode in front";
    outcome = elemAt xkb_start_arguments 0;
    expectation = "--unicode";
  }
  {
    name = "vlock authenticates without a session";
    outcome = (offered_value "kbd" "authentication").services;
    expectation = [
      {
        name = "vlock";
        purpose = "screen_unlock";
        session = null;
      }
    ];
  }
  {
    name = "the root receives the program kbd and the file of the console";
    outcome = {
      programs = map (
        program: (parseDrvName program.name).name
      ) (offered_value "kbd" "root").programs;
      files = map (file: file.path) (offered_value "kbd" "root").configuration_files;
    };
    expectation = {
      programs = [ "kbd" ];
      files = [ "/etc/vconsole.conf" ];
    };
  }
  {
    name = "a catalog of xkb changes the file of the console";
    outcome =
      (elemAt (offered_value "kbd" "root").configuration_files 0).source
      == (elemAt (offered_value "xkb" "root").configuration_files 0).source;
    expectation = false;
  }
  {
    name = "a model, a variant or options with the catalog kbd is an error at the keyboard";
    outcome = {
      kbd = error_variants (described_outcome "kbd" terminating_keyboard).errors;
      xkb = error_variants (described_outcome "xkb" terminating_keyboard).errors;
      plain =
        error_variants
          (keyboard_outcome "kbd" flavor_keyboard { layout = "de"; }).errors;
    };
    expectation = {
      kbd = [ "type_mismatch" ];
      xkb = [ ];
      plain = [ ];
    };
  }
  {
    name = "the console types with the layout of the keyboard of the flavor";
    outcome = keymap_arguments flavor_keyboard { };
    expectation = [ "de" ];
  }
  {
    name = "a layout of the console wins over the layout of the flavor";
    outcome = keymap_arguments flavor_keyboard { layout = "us"; };
    expectation = [ "us" ];
  }
  {
    name = "a console without a keyboard of the flavor types with its own layout";
    outcome = keymap_arguments null { layout = "fr"; };
    expectation = [ "fr" ];
  }
  {
    name = "the options of the keyboard of the flavor are no error with the catalog kbd";
    outcome = error_variants (outcome "kbd").errors;
    expectation = [ ];
  }
  {
    name = "a console that declines the keyboard loads no keymap and writes no file";
    outcome = {
      init = (realization_value declined_outcome "services").phases.start;
      initramfs = (realization_value declined_outcome "early").phases.console;
      files = (realization_value declined_outcome "root").configuration_files;
    };
    expectation = {
      init = [ ];
      initramfs = [ ];
      files = [ ];
    };
  }
  {
    name = "a console without any layout loads no keymap";
    outcome = (realization_value bare_outcome "services").phases.start;
    expectation = [ ];
  }
  {
    name = "users whose keyboards differ leave the console without a keymap of theirs";
    outcome =
      (head
        (adapter.implementation {
          settings = settings_for { layout_catalog = "kbd"; };
          node = exception { };
          dependencies.keyboard = {
            alice = flavor_keyboard;
            bob = flavor_keyboard // {
              layout = "us";
            };
          };
        }).interface.realization.services
      ).phases.start;
    expectation = [ ];
  }
]
