{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    process
    ;
  inherit (packages)
    callPackage
    coreutils
    lib
    writeShellApplication
    ;
  inherit (lib) escapeShellArg;
  service_package = callPackage ./program { };
  notification = callPackage ./notification { };
  activation = callPackage ./activation { };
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
  authorization_step =
    players:
    process.program_step "anti_cheat_players"
      "${authorization_program players}/bin/easy-anti-cheat-players"
      [ ]
      [ "activation" ];
  service_invocation =
    process.invocation "${activation}/bin/easy-anti-cheat-activation" [
      service_path
    ]
    // {
      environment.LD_LIBRARY_PATH = "${notification}/lib";
    };
in
adapter {
  port = ports.flavors.applications.games.anti_cheat;
  name = "easy_anti_cheat";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.base.hierarchy
  ];
  implementation =
    { node, ... }:
    {
      contributions = [
        (contribution ports.flavors.startup.init {
          services = [
            {
              name = "easy_anti_cheat";
              log.name = "easy_anti_cheat";
              invocation = service_invocation;
            }
          ];
        })
        (contribution ports.flavors.base.hierarchy {
          links = [
            {
              path = service_path;
              target = "${service_package}/bin/easyanticheat_eos";
            }
          ];
          steps.transition = [ (authorization_step node.players) ];
        })
      ];
    };
}
