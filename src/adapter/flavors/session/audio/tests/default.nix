{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos)
    filling
    type
    ;
  audio = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
  filled_settings =
    value:
    filling {
      type = audio.settings;
      inherit value;
    };
  settings_errors =
    value:
    type.errors {
      type = audio.settings;
      inherit value;
    };
  error_variant = stated_error: stated_error.variant;
  error_path = stated_error: stated_error.path;
  errors = value: map error_variant (settings_errors value);
  error_paths = value: map error_path (settings_errors value);
in
[
  {
    name = "the sound server of a person is an option of the flavor";
    outcome = audio.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the sound server of a person needs an activation";
    outcome = audio.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the sound server of a person is a role of an account";
    outcome = map marker_name audio.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a person has one sound server and no entries";
    outcome = audio.entry;
    expectation = null;
  }
  {
    name = "a sound server left out has a quantum of 1024 and the rate 48000";
    outcome = (filled_settings { }).clock;
    expectation = {
      rate = 48000;
      quantum = 1024;
      allowed_rates = [ 48000 ];
    };
  }
  {
    name = "the clock of a sound server keeps the rates it leaves out";
    outcome = (filled_settings { clock.quantum = 256; }).clock;
    expectation = {
      rate = 48000;
      quantum = 256;
      allowed_rates = [ 48000 ];
    };
  }
  {
    name = "a clock with a quantum and a list of rates conforms";
    outcome = errors {
      clock = {
        quantum = 512;
        allowed_rates = [
          44100
          48000
        ];
      };
    };
    expectation = [ ];
  }
  {
    name = "a quantum that is text is no setting of the clock";
    outcome = error_paths { clock.quantum = "low"; };
    expectation = [
      [
        "clock"
        "quantum"
      ]
    ];
  }
  {
    name = "a rate that is text is no element of the allowed rates";
    outcome = errors { clock.allowed_rates = [ "48000" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting the clock does not declare is refused";
    outcome = errors { clock.latency = 5; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the sound server offers its socket by its protocol and its path";
    outcome = attrNames audio.interface.fields.socket.type.fields;
    expectation = [
      "path"
      "protocol"
    ];
  }
  {
    name = "a socket of a protocol the port does not know is refused";
    outcome = map error_variant (
      type.errors {
        type = audio.interface;
        value.socket = {
          protocol = "jack";
          path = "jack/default";
        };
      }
    );
    expectation = [ "type_mismatch" ];
  }
]
