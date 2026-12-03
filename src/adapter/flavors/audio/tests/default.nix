{ cymenixos, ... }:
let
  server = import ../server { inherit cymenixos; };
  speech_synthesizer = import ../speech_synthesizer { inherit cymenixos; };
  port_summary = port: {
    presence = port.presence.name;
    markers = map (marker: marker.name) port.markers;
  };
  machine_option = {
    presence = "option";
    markers = [ "authority.machine" ];
  };
in
[
  {
    name = "the audio of the machine is an option of the machine";
    outcome = port_summary server;
    expectation = machine_option;
  }
  {
    name = "the speech synthesizer is an option of the machine";
    outcome = port_summary speech_synthesizer;
    expectation = machine_option;
  }
]
