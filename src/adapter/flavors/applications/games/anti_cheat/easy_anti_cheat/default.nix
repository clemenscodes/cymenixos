{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep elem filter;
  inherit (cymenixos)
    adapter
    error
    packages
    ports
    process
    structure
    type
    ;
  inherit (packages)
    callPackage
    coreutils
    lib
    makeDesktopItem
    symlinkJoin
    writeShellApplication
    ;
  inherit (lib) escapeShellArg optional;
  service_package = callPackage ./program { };
  source = callPackage ./source { };
  notification = callPackage ./notification { inherit source; };
  activation = callPackage ./activation { inherit source; };
  service_path = "/usr/local/bin/easyanticheat_eos";
  authorization_directory = "/var/lib/easyanticheat_eos/authorizedusers";
  player_lines =
    player:
    let
      account = escapeShellArg player;
    in
    ''
      player_identifier=$(id --user ${account})
      touch "${authorization_directory}/$player_identifier"
    '';
  authorization_program =
    players:
    writeShellApplication {
      name = "easy-anti-cheat-players";
      runtimeInputs = [ coreutils ];
      text = ''
        rm --recursive --force "${authorization_directory}"
        install --directory --mode=0755 "${authorization_directory}"
      ''
      + concatStringsSep "" (map player_lines players);
    };
  authorization_invocation =
    players:
    process.invocation
      "${authorization_program players}/bin/easy-anti-cheat-players"
      [ ];
  service_invocation =
    programs:
    process.invocation "${programs.activation}/bin/socket-activation" [
      "--socket"
      "easyanticheat_eos"
      "--variable"
      "EAC_MODE_SERVICE=1"
      service_path
    ]
    // {
      environment.LD_LIBRARY_PATH = "${programs.notification}/lib";
    };
  restart_name = "easy-anti-cheat-restart";
  restart_script =
    flavor: restart_program:
    writeShellApplication {
      name = restart_name;
      text = ''
        if cymenixos next ${escapeShellArg flavor}; then
          exec ${restart_program}
        fi
        echo "error: ${restart_name}: no next start of ${flavor}" >&2
        read -r _
        exit 1
      '';
    };
  restart_entry =
    flavor:
    makeDesktopItem {
      name = restart_name;
      desktopName = "Restart into ${flavor}";
      comment = "Starts the flavor ${flavor} once and restarts the machine";
      exec = restart_name;
      terminal = true;
      icon = "system-reboot";
      categories = [ "Game" ];
    };
  restart_package =
    flavor: restart_program:
    symlinkJoin {
      name = restart_name;
      paths = [
        (restart_script flavor restart_program)
        (restart_entry flavor)
      ];
    };
  restart_error = error.mismatch.type {
    path = [ "start_flavor" ];
    expectation = "a login of the flavor whose actions restart the machine";
    finding = "a flavor without such a login";
  };
in
adapter {
  port = ports.flavors.applications.games.anti_cheat;
  name = "easy_anti_cheat";
  realizations = [
    "root"
    "services"
  ];
  required_realizations = [ "root" ];
  kernel_interfaces = [ "linux" ];
  dependencies = {
    users = type.adapter ports.system.users;
    login = type.option (type.adapter ports.flavors.session.login);
  };
  settings = structure "easy anti cheat" {
    start_flavor = structure.field (type.option type.text) { default = null; };
    activation = structure.field type.derivation { default = activation; };
    notification = structure.field type.derivation { default = notification; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (settings) start_flavor;
      login_actions =
        if dependencies.login == null then null else dependencies.login.actions;
      restart_program = if login_actions == null then null else login_actions.restart;
      restart_presence = start_flavor != null && restart_program != null;
      restart_errors = optional (
        start_flavor != null && restart_program == null
      ) restart_error;
      restart_programs = optional restart_presence (
        restart_package start_flavor restart_program
      );
      account_absence = player: !(elem player dependencies.users.accounts);
      absent_players = filter account_absence node.players;
      player_error =
        player:
        error.absence.entry {
          path = [
            "players"
            player
          ];
          key = "system.users.accounts";
          entry_name = player;
        };
    in
    {
      errors = map player_error absent_players ++ restart_errors;
      interface.realization = {
        root = [
          {
            links = [
              {
                path = service_path;
                target = "${service_package}/bin/easyanticheat_eos";
              }
            ];
            phases.transition = [ (authorization_invocation node.players) ];
            programs = restart_programs;
          }
        ];
        services = [
          {
            services = [
              {
                name = "easy_anti_cheat";
                log.name = "easy_anti_cheat";
                invocation = service_invocation settings;
              }
            ];
          }
        ];
      };
    };
}
