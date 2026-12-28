{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos) type;
  server = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
  error_variant = stated_error: stated_error.variant;
  protocol_errors =
    protocols:
    map error_variant (
      type.errors {
        type = server.interface;
        value = { inherit protocols; };
      }
    );
in
[
  {
    name = "the audio of the machine is an option of the flavor";
    outcome = server.adapters.name;
    expectation = "optional";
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
    name = "the audio of the machine offers the protocols of its server and no package";
    outcome = attrNames server.interface.fields;
    expectation = [ "protocols" ];
  }
  {
    name = "the protocols that several servers serve are protocols of the port";
    outcome = protocol_errors [
      "pulseaudio"
      "alsa"
      "jack"
    ];
    expectation = [ ];
  }
  {
    name = "the protocol one server retains to itself is no protocol of the port";
    outcome = protocol_errors [ "pipewire" ];
    expectation = [ "type_mismatch" ];
  }
]
