{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos)
    filling
    packages
    type
    ;
  inherit (builtins) head match unsafeDiscardStringContext;
  inherit (fixture) program_names;
  launcher =
    cymenixos.tree.nodes."flavors/applications/games/launchers".adapters.epic_games_launcher;
  settings =
    value:
    filling {
      type = launcher.settings;
      inherit value;
    };
  outcome =
    value: keyboard:
    launcher.implementation {
      settings = settings value;
      dependencies = { inherit keyboard; };
    };
  homes = value: (outcome value null).interface.realization.home;
  layouts.session_variables = [
    {
      name = "XKB_CONFIG_ROOT";
      value = "/keyboard/xkb";
    }
  ];
  wrapper_text =
    keyboard:
    let
      inherit (head (outcome { } keyboard).interface.realization.home) programs;
    in
    unsafeDiscardStringContext (head programs).installPhase;
in
[
  {
    name = "the launcher reads the keyboard of the flavor where it has one";
    outcome =
      launcher.dependencies.keyboard
      == type.option (type.adapter cymenixos.tree.ports.flavors.input.keyboard);
    expectation = true;
  }
  {
    name = "the launcher of Epic Games comes from its own package by default";
    outcome = program_names (homes { });
    expectation = [ "epic-games-launcher" ];
  }
  {
    name = "the declared package of the launcher reaches the programs of the account";
    outcome = program_names (homes {
      package = packages.hello;
    });
    expectation = [ "hello" ];
  }
  {
    name = "the library of the launcher persists across starts";
    outcome = cymenixos.linux.field_values [
      "persistence"
      "directories"
    ] (homes { });
    expectation = [ ".local/share/com.epicgames.eglv2" ];
  }
  {
    name = "the launcher reads the layouts of the keyboard from the variables of the keyboard";
    outcome = {
      keyboard =
        match ".*--set-default XKB_CONFIG_ROOT /keyboard/xkb.*" (wrapper_text layouts)
        != null;
      plain = match ".*XKB_CONFIG_ROOT.*" (wrapper_text null) != null;
    };
    expectation = {
      keyboard = true;
      plain = false;
    };
  }
]
