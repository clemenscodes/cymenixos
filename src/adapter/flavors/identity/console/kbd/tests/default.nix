{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    elemAt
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
    (describe_step (
      elemAt
        (elemAt (keyboard_outcome "kbd" keyboard value).contributions 0)
        .value.start_steps
        0
    )).arguments;
  declined_outcome = keyboard_outcome "kbd" flavor_keyboard {
    presence = "absence";
  };
  bare_outcome = keyboard_outcome "kbd" null { };
  contribution_value =
    stated_outcome: position: (elemAt stated_outcome.contributions position).value;
  contributed =
    catalog: position: (elemAt (outcome catalog).contributions position).value;
  describe_step = step: {
    inherit (step) name;
    program = baseNameOf step.invocation.program;
    arguments = map (argument: argument.text) step.invocation.arguments;
  };
  settings_errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
  xkb_start_step = elemAt (contributed "xkb" 0).start_steps 0;
  xkb_start_arguments = (describe_step xkb_start_step).arguments;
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
    name = "the console contributes to four receivers";
    outcome = map (
      contribution: concatStringsSep "." contribution.receiver.path
    ) (outcome "kbd").contributions;
    expectation = [
      "flavors.startup.init"
      "flavors.startup.initramfs"
      "flavors.security.authentication.stack"
      "flavors.base.hierarchy"
    ];
  }
  {
    name = "the init loads the layout of kbd with loadkeys";
    outcome = map describe_step (contributed "kbd" 0).start_steps;
    expectation = [
      {
        name = "console_keyboard";
        program = "loadkeys";
        arguments = [ "de" ];
      }
    ];
  }
  {
    name = "the initramfs loads the layout after the devices exist";
    outcome = map (step: step.predecessors) (contributed "kbd" 1).steps.console;
    expectation = [ [ "devices" ] ];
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
      xkb = (contributed "xkb" 1).contents == [ (elemAt xkb_start_arguments 1) ];
      kbd = (contributed "kbd" 1).contents;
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
    outcome = (contributed "kbd" 2).services;
    expectation = [
      {
        name = "vlock";
        session = null;
      }
    ];
  }
  {
    name = "the hierarchy receives the program kbd and the file of the console";
    outcome = {
      programs =
        map (program: (parseDrvName program.name).name)
          (contributed "kbd" 3).programs;
      files = map (file: file.path) (contributed "kbd" 3).configuration_files;
    };
    expectation = {
      programs = [ "kbd" ];
      files = [ "/etc/vconsole.conf" ];
    };
  }
  {
    name = "a catalog of xkb changes the file of the console";
    outcome =
      (elemAt (contributed "kbd" 3).configuration_files 0).source
      == (elemAt (contributed "xkb" 3).configuration_files 0).source;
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
      init = (contribution_value declined_outcome 0).start_steps;
      initramfs = (contribution_value declined_outcome 1).steps.console;
      files = (contribution_value declined_outcome 3).configuration_files;
    };
    expectation = {
      init = [ ];
      initramfs = [ ];
      files = [ ];
    };
  }
  {
    name = "a console without any layout loads no keymap";
    outcome = (contribution_value bare_outcome 0).start_steps;
    expectation = [ ];
  }
  {
    name = "users whose keyboards differ leave the console without a keymap of theirs";
    outcome =
      (elemAt
        (adapter.implementation {
          settings = settings_for { layout_catalog = "kbd"; };
          node = exception { };
          dependencies.keyboard = {
            alice = flavor_keyboard;
            bob = flavor_keyboard // {
              layout = "us";
            };
          };
        }).contributions
        0
      ).value.start_steps;
    expectation = [ ];
  }
]
