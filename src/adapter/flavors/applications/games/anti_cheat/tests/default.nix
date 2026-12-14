{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree.nodes."flavors/applications/games/anti_cheat") port;
  variant = stated_error: stated_error.variant;
  errors =
    value:
    map variant (
      type.errors {
        type = port.settings;
        inherit value;
      }
    );
in
[
  {
    name = "the services of anti cheat are a list of adapters side by side";
    outcome = port.adapters.name;
    expectation = "list";
  }
  {
    name = "an anti cheat authorizes no player by default";
    outcome =
      (filling {
        type = port.settings;
        value = { };
      }).players;
    expectation = [ ];
  }
  {
    name = "an anti cheat names its players by their accounts";
    outcome = errors { players = [ "alice" ]; };
    expectation = [ ];
  }
  {
    name = "a player that is a number is no account";
    outcome = errors { players = [ 1000 ]; };
    expectation = [ "type_mismatch" ];
  }
]
