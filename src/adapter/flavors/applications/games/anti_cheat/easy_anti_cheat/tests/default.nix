{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    head
    map
    match
    ;
  node_path = "flavors/applications/games/anti_cheat";
  easy_anti_cheat = cymenixos.tree.nodes.${node_path}.adapters.easy_anti_cheat;
  adapter_settings =
    value:
    cymenixos.filling {
      type = easy_anti_cheat.settings;
      inherit value;
    };
  replacement_activation = derivation {
    name = "replacement-activation";
    system = "x86_64-linux";
    builder = "/bin/sh";
  };
  restart_outcome =
    login:
    easy_anti_cheat.implementation {
      node.players = [ "alice" ];
      settings = adapter_settings { start_flavor = "eac"; };
      dependencies = {
        users.accounts = [ "alice" ];
        inherit login;
      };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  restart_login.actions.restart = "/nix/store/a-session-restart/bin/session-restart";
  restart_root_work = head (restart_outcome restart_login)
    .interface.realization.root;
  settings_outcome =
    players: value:
    easy_anti_cheat.implementation {
      node = { inherit players; };
      settings = adapter_settings value;
      dependencies = {
        users.accounts = [ "alice" ];
        login = null;
      };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  implementation_outcome = players: settings_outcome players { };
  outcome = implementation_outcome [ "alice" ];
  channel_value = channel: head outcome.interface.realization.${channel};
  service = head (channel_value "services").services;
  root_work = channel_value "root";
  link = head root_work.links;
  argument_text = argument: argument.text;
  store_presence = pattern: text: match pattern text != null;
  activation_directory = "/nix/store/[^/]*-socket-activation-0.1.0/bin";
  activation_pattern = "${activation_directory}/socket-activation";
  notification_pattern = "/nix/store/[^/]*-notification-0.1.0/lib";
  replacement_outcome = settings_outcome [ "alice" ] {
    activation = replacement_activation;
  };
  replacement_service = head (head replacement_outcome.interface.realization.services)
  .services;
  program_pattern = "/nix/store/[^/]*-easyanticheat-eos-0.1.7/bin/easyanticheat_eos";
in
[
  {
    name = "easy anti cheat offers its realization to the root and to the services";
    outcome = attrNames outcome.interface.realization;
    expectation = [
      "root"
      "services"
    ];
  }
  {
    name = "easy anti cheat runs its activation as the service easy_anti_cheat";
    outcome = {
      inherit (service) name;
      program = store_presence activation_pattern service.invocation.program;
      arguments = map argument_text service.invocation.arguments;
    };
    expectation = {
      name = "easy_anti_cheat";
      program = true;
      arguments = [
        "--socket"
        "easyanticheat_eos"
        "--variable"
        "EAC_MODE_SERVICE=1"
        "/usr/local/bin/easyanticheat_eos"
      ];
    };
  }
  {
    name = "a configuration replaces the program of the activation through its setting";
    outcome = replacement_service.invocation.program;
    expectation = "${replacement_activation}/bin/socket-activation";
  }
  {
    name = "only the service of easy anti cheat finds its notification library";
    outcome = store_presence notification_pattern service.invocation.environment.LD_LIBRARY_PATH;
    expectation = true;
  }
  {
    name = "the program of epic is written at the path where its launcher finds it";
    outcome = {
      inherit (link) path;
      target = store_presence program_pattern link.target;
    };
    expectation = {
      path = "/usr/local/bin/easyanticheat_eos";
      target = true;
    };
  }
  {
    name = "every activation authorizes the players after the accounts exist";
    outcome = map (
      invocation: baseNameOf invocation.program
    ) root_work.phases.transition;
    expectation = [ "easy-anti-cheat-players" ];
  }
  {
    name = "easy anti cheat writes no library below /usr/lib";
    outcome = root_work.programs or [ ];
    expectation = [ ];
  }
  {
    name = "a player with an account of the machine is no error";
    outcome = outcome.errors;
    expectation = [ ];
  }
  {
    name = "a player without an account of the machine is refused before any activation";
    outcome = map (stated_error: {
      inherit (stated_error) variant path;
    }) (implementation_outcome [ "bob" ]).errors;
    expectation = [
      {
        variant = "entry_absence";
        path = [
          "players"
          "bob"
        ];
      }
    ];
  }
  {
    name = "easy anti cheat offers the restart into the flavor of its start where it names one";
    outcome = map (program: program.name) restart_root_work.programs;
    expectation = [ "easy-anti-cheat-restart" ];
  }
  {
    name = "a start flavor without a login that restarts the machine is refused";
    outcome =
      map (stated_error: stated_error.variant)
        (restart_outcome null).errors;
    expectation = [ "type_mismatch" ];
  }
]
