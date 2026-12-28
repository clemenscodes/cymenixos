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
    name = "the sound server of an account is an option of the flavor";
    outcome = audio.adapters.name;
    expectation = "optional";
  }
  {
    name = "a change of the sound server of an account needs an activation";
    outcome = audio.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the sound server of an account is a role of an account";
    outcome = map marker_name audio.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "an account has one sound server and no entries";
    outcome = audio.entry;
    expectation = null;
  }
  {
    name =
      "a sound server left out retains the clock of pipewire itself, "
      + "a period of 1024 frames between 32 and 2048 and the rate 48000";
    outcome = (filled_settings { }).clock;
    expectation = {
      rate = 48000;
      period = {
        size = 1024;
        minimum = 32;
        maximum = 2048;
      };
      allowed_rates = [ 48000 ];
    };
  }
  {
    name = "the clock of a sound server retains the values it leaves out";
    outcome = (filled_settings { clock.period.size = 256; }).clock;
    expectation = {
      rate = 48000;
      period = {
        size = 256;
        minimum = 32;
        maximum = 2048;
      };
      allowed_rates = [ 48000 ];
    };
  }
  {
    name = "a sound server left out names no mixer";
    outcome = (filled_settings { }).mixer;
    expectation = null;
  }
  {
    name = "a mixer that is text is no setting of the sound server";
    outcome = errors { mixer = "pavucontrol"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a flat period beside its bounds is refused";
    outcome = errors { clock.period = 256; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a clock with a period and a list of rates conforms";
    outcome = errors {
      clock = {
        period.size = 512;
        allowed_rates = [
          44100
          48000
        ];
      };
    };
    expectation = [ ];
  }
  {
    name = "a period that is text is no setting of the clock";
    outcome = error_paths { clock.period.minimum = "low"; };
    expectation = [
      [
        "clock"
        "period"
        "minimum"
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
    name =
      "the sound server offers its mixer, the switch of its outputs and the actions of its"
      + " volume, and never a socket, which only a system knows";
    outcome = attrNames audio.interface.fields;
    expectation = [
      "mixer"
      "output_switch"
      "volume"
    ];
  }
  {
    name = "the volume of the sound server changes by five percent without a limit by default";
    outcome = (filled_settings { }).volume;
    expectation = {
      increment = 5;
      limit = null;
    };
  }
  {
    name = "a limit of the volume that is text is refused";
    outcome = errors { volume.limit = "150%"; };
    expectation = [ "type_mismatch" ];
  }
]
