{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  audio_interfaces = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) audio_interfaces.markers;
  filled_settings =
    value:
    filling {
      type = audio_interfaces.settings;
      inherit value;
    };
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = audio_interfaces.settings;
        inherit value;
      }
    );
  microphone = {
    position = 1;
    controls = {
      gain_decibels = 35;
      phantom_power = "supply";
      clip_protection = "activity";
    };
  };
  studio = {
    serial = "S2AJV133401118";
    inputs = { inherit microphone; };
  };
  studio_input = input: {
    devices.studio = studio // {
      inputs.microphone = input;
    };
  };
  controlled_microphone = controls: microphone // { inherit controls; };
  studio_controls = controls: studio_input (controlled_microphone controls);
  filled_studio =
    (filled_settings { devices = { inherit studio; }; }).devices.studio;
  bare_settings = filled_settings (studio_input {
    position = 2;
  });
  bare_input = bare_settings.devices.studio;
in
[
  {
    name = "the audio interfaces cost an activation to change";
    outcome = audio_interfaces.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the audio interfaces are an option a flavor may leave out";
    outcome = audio_interfaces.presence.name;
    expectation = "option";
  }
  {
    name = "the audio interfaces belong to the authority of the machine";
    outcome = marker_names;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a flavor selects its audio interfaces side by side as a list of adapters";
    outcome = {
      cardinality = audio_interfaces.adapters.name;
      inherit (audio_interfaces) entry;
    };
    expectation = {
      cardinality = "list";
      entry = null;
    };
  }
  {
    name = "a flavor names no audio interface by default";
    outcome = (filled_settings { }).devices;
    expectation = { };
  }
  {
    name = "an interface states its serial and the controls of its inputs";
    outcome = filled_studio;
    expectation = studio;
  }
  {
    name = "an interface without inputs leaves every input as it is";
    outcome =
      (filled_settings { devices.studio.serial = "S2AJV133401118"; })
      .devices.studio.inputs;
    expectation = { };
  }
  {
    name = "a control the configuration leaves out keeps the stored value";
    outcome = bare_input.inputs.microphone.controls;
    expectation = {
      gain_decibels = null;
      phantom_power = null;
      clip_protection = null;
    };
  }
  {
    name = "an interface without its serial misses a field";
    outcome = setting_variants { devices.studio.inputs = { }; };
    expectation = [ "field_absence" ];
  }
  {
    name = "an input without its position misses a field";
    outcome = setting_variants (studio_input {
      controls = { };
    });
    expectation = [ "field_absence" ];
  }
  {
    name = "a gain that is a text is refused";
    outcome = setting_variants (studio_controls {
      gain_decibels = "35";
    });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a phantom power beside its absence and its supply is refused";
    outcome = setting_variants (studio_controls {
      phantom_power = "on";
    });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a clip protection that is a truth value is refused";
    outcome = setting_variants (studio_controls {
      clip_protection = true;
    });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a control that the port does not declare is refused";
    outcome = setting_variants (studio_controls {
      air = "presence";
    });
    expectation = [ "field_excess" ];
  }
  {
    name = "a setting that the port does not declare is refused";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
]
