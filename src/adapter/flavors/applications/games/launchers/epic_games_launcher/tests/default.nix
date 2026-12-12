{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling packages;
  inherit (builtins) head match unsafeDiscardStringContext;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture) implementation_values program_names;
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
  contributions = value: implementation_values (outcome value null);
  registry.registry.directory = "/keyboard/xkb";
  wrapper_text =
    keyboard:
    let
      inherit (head (implementation_values (outcome { } keyboard))) programs;
    in
    unsafeDiscardStringContext (head programs).installPhase;
in
[
  {
    name = "the launcher of Epic Games comes from its own package by default";
    outcome = program_names (contributions { });
    expectation = [ "epic-games-launcher" ];
  }
  {
    name = "the declared package of the launcher reaches the programs of the person";
    outcome = program_names (contributions {
      package = packages.hello;
    });
    expectation = [ "hello" ];
  }
  {
    name = "the library of the launcher persists across starts";
    outcome = contribution.values [
      "persistence"
      "directories"
    ] (contributions { });
    expectation = [ ".local/share/com.epicgames.eglv2" ];
  }
  {
    name = "the launcher reads the layouts of the keyboard from the registry of the keyboard";
    outcome = {
      keyboard =
        match ".*--set-default XKB_CONFIG_ROOT /keyboard/xkb.*" (wrapper_text registry)
        != null;
      plain = match ".*XKB_CONFIG_ROOT.*" (wrapper_text null) != null;
    };
    expectation = {
      keyboard = true;
      plain = false;
    };
  }
]
