{ cymenixos }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos.tree.ports.flavors.applications.media.music) player;
  marker_name = marker: marker.name;
  inherit (player.dependencies) server;
in
[
  {
    name = "the player of music is an option of a flavor";
    outcome = player.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the player of music needs an activation";
    outcome = player.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the player of music is a role of a user";
    outcome = map marker_name player.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the player of music requires the server of music";
    outcome = {
      dependencies = attrNames player.dependencies;
      inherit (server) variant;
      port = server.port.key;
    };
    expectation = {
      dependencies = [ "server" ];
      variant = "adapter";
      port = "flavors.(flavor).applications.media.music.server";
    };
  }
]
