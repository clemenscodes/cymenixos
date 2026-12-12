{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  server = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
in
[
  {
    name = "the audio of the machine is an option of the flavor";
    outcome = server.presence.name;
    expectation = "option";
  }
  {
    name = "replacing the audio of the machine costs an activation";
    outcome = server.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the audio of the machine belongs to the machine";
    outcome = map marker_name server.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the clock of a sound server is no setting of the machine";
    outcome = server.settings.fields;
    expectation = { };
  }
  {
    name = "the audio of the machine offers the package and the protocols of its server";
    outcome = attrNames server.interface.fields;
    expectation = [
      "package"
      "protocols"
    ];
  }
]
