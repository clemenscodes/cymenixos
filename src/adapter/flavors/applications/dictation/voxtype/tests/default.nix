{ cymenixos, ... }:
let
  inherit (builtins) elem filter head;
  inherit (cymenixos) filling;
  node = cymenixos.tree.nodes."flavors/applications/dictation";
  inherit (node.adapters) voxtype;
  settings = filling {
    type = voxtype.settings;
    value = { };
  };
  vulkan_graphics.discrete.vulkan = "presence";
  plain_graphics.integrated.vulkan = "absence";
  dependent_implementation =
    {
      port_value ? { },
      settings_value ? { },
      region ? null,
      graphics ? vulkan_graphics,
    }:
    voxtype.implementation {
      node = filling {
        type = node.port.settings;
        value = port_value;
      };
      settings = filling {
        type = voxtype.settings;
        value = settings_value;
      };
      contributions = [ ];
      dependencies = {
        inherit region graphics;
      };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  implementation = port_value: dependent_implementation { inherit port_value; };
  outcome = implementation { };
  program_package =
    arguments:
    head (received_value "preferences.(user)" (dependent_implementation arguments))
      .programs;
  german_region.language = {
    tag = "de-DE";
    code = "de";
    locale = "de_DE.UTF-8";
  };
  toggle_chord = {
    modifiers = [ "SUPER" ];
    key = "T";
  };
  cancellation_chord = {
    modifiers = [
      "SUPER"
      "SHIFT"
    ];
    key = "T";
  };
  declared_outcome = implementation {
    chords = {
      toggle = toggle_chord;
      cancellation = cancellation_chord;
    };
    output.target = "clipboard";
    notifications = {
      start = "absence";
      stop = "absence";
      transcription = "absence";
    };
    transcription = {
      punctuation = "presence";
      translation = "absence";
    };
    language = "de";
  };
  receiver_key = contribution: contribution.receiver.key;
  received_value =
    key: implementation_outcome:
    let
      receiver_match = contribution: receiver_key contribution == key;
    in
    (head (filter receiver_match implementation_outcome.contributions)).value;
  preferences = received_value "preferences.(user)" outcome;
  desktop = received_value "flavors.(flavor).session.desktop";
  argument_text = argument: argument.text;
  service = head preferences.session.services.graphical_session;
  binding_chord = binding: binding.chord;
  binding_command = binding: binding.command;
  inherit (cymenixos.packages) fetchurl formats;
  model_file = fetchurl { inherit (settings.model) url hash; };
  plain_configuration = {
    engine = "whisper";
    state_file = "auto";
    hotkey.enabled = false;
    text = { };
    whisper.model = "${model_file}";
    output.notification = { };
  };
  declared_configuration = plain_configuration // {
    text.spoken_punctuation = true;
    whisper = plain_configuration.whisper // {
      language = "de";
      translate = false;
    };
    output = {
      mode = "clipboard";
      notification = {
        on_recording_start = false;
        on_recording_stop = false;
        on_transcription = false;
      };
    };
  };
  configuration_file =
    value: "${(formats.toml { }).generate "config.toml" value}";
  configuration_source =
    implementation_outcome:
    (head (received_value "preferences.(user)" implementation_outcome).files)
    .source;
in
[
  {
    name = "voxtype contributes bindings to the desktop and its daemon to the person";
    outcome = map receiver_key outcome.contributions;
    expectation = [
      "flavors.(flavor).session.desktop"
      "preferences.(user)"
    ];
  }
  {
    name = "voxtype transcribes with large-v3-turbo, built with Vulkan where the graphics offer it";
    outcome = {
      model = settings.model.url;
      vulkan = elem "gpu-vulkan" (program_package { }).buildFeatures;
      plain =
        elem "gpu-vulkan"
          (program_package { graphics = plain_graphics; }).buildFeatures;
    };
    expectation = {
      model = "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-large-v3-turbo.bin";
      vulkan = true;
      plain = false;
    };
  }
  {
    name = "voxtype runs its daemon as a service of the graphical session, which names the display";
    outcome = {
      inherit (service) name;
      arguments = map argument_text service.invocation.arguments;
    };
    expectation = {
      name = "voxtype";
      arguments = [ "daemon" ];
    };
  }
  {
    name = "voxtype runs no service of the login, which knows no display";
    outcome = preferences.session.services.login or [ ];
    expectation = [ ];
  }
  {
    name = "voxtype binds no chord by default";
    outcome = (desktop outcome).key_bindings;
    expectation = [ ];
  }
  {
    name = "voxtype binds the declared chords of the toggle and the cancellation";
    outcome = {
      chords = map binding_chord (desktop declared_outcome).key_bindings;
      commands = map binding_command (desktop declared_outcome).key_bindings;
    };
    expectation = {
      chords = [
        toggle_chord
        cancellation_chord
      ];
      commands = [
        "${program_package { }}/bin/voxtype record toggle"
        "${program_package { }}/bin/voxtype record cancel"
      ];
    };
  }
  {
    name = "voxtype leaves every choice of the person to its own defaults";
    outcome = configuration_source outcome;
    expectation = configuration_file plain_configuration;
  }
  {
    name = "voxtype writes the declared output, notifications, transcription and language";
    outcome = configuration_source declared_outcome;
    expectation = configuration_file declared_configuration;
  }
  {
    name = "voxtype places its configuration below the configuration of the person";
    outcome = map (file: file.path) preferences.files;
    expectation = [ ".config/voxtype/config.toml" ];
  }
  {
    name = "voxtype streams its state as JSON through its interface";
    outcome = map (argument: argument.text) outcome.interface.status.arguments;
    expectation = [
      "status"
      "--follow"
      "--format"
      "json"
    ];
  }
  {
    name = "voxtype transcribes in the language of the region of the flavor";
    outcome = configuration_source (dependent_implementation {
      region = german_region;
    });
    expectation = configuration_file (
      plain_configuration
      // {
        whisper = plain_configuration.whisper // {
          language = "de";
        };
      }
    );
  }
  {
    name = "a stated language of the dictation wins over the region";
    outcome = configuration_source (dependent_implementation {
      region = german_region;
      port_value.language = "en";
    });
    expectation = configuration_file (
      plain_configuration
      // {
        whisper = plain_configuration.whisper // {
          language = "en";
        };
      }
    );
  }
  {
    name = "voxtype keeps its own language where the node declines the region";
    outcome = configuration_source (dependent_implementation {
      region = german_region;
      port_value.region.presence = "absence";
    });
    expectation = configuration_file plain_configuration;
  }
  {
    name = "an exception of the region without a region of the flavor is an error";
    outcome =
      map (stated_error: stated_error.variant)
        (dependent_implementation {
          port_value.region.language.code = "de";
        }).errors;
    expectation = [ "concern_absence" ];
  }
]
