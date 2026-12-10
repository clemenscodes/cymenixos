{ cymenixos }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos.tree.ports.flavors.applications.media.music) player;
  marker_name = marker: marker.name;
  inherit (player.dependencies) servers;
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
    name = "every player of music is one of a list of adapters";
    outcome = player.adapters.name;
    expectation = "list";
  }
  {
    name = "the player of music reads every server of music";
    outcome = {
      dependencies = attrNames player.dependencies;
      inherit (servers) variant;
      port = servers.element.port.key;
    };
    expectation = {
      dependencies = [ "servers" ];
      variant = "map";
      port = "flavors.(flavor).applications.media.music.server";
    };
  }
]
