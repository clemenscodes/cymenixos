{ cymenixos, ... }:
let
  inherit (cymenixos.packages) fetchurl formats voxtype;
  inherit (cymenixos)
    adapter
    contribution
    ports
    structure
    type
    ;
  inherit (cymenixos.process) invocation;
  inherit (ports.flavors.session) desktop;
  inherit (structure) field;
  model = structure "voxtype model" {
    url = field type.text { };
    hash = field type.text { };
  };
  turbo_model = {
    url = "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-large-v3-turbo.bin";
    hash = "sha256-H8cPd0046xaZk6w5Huo1fvR8iHV+9y7llDh5t+jivGk=";
  };
  graphics_voxtype = voxtype.override { vulkanSupport = true; };
  toml = formats.toml { };
  chord = modifiers: key: { inherit modifiers key; };
in
adapter {
  port = ports.flavors.applications.dictation;
  name = "voxtype";
  receivers = [
    desktop
    ports.preferences
  ];
  settings = structure "voxtype" {
    package = field type.derivation { default = graphics_voxtype; };
    model = field model { default = turbo_model; };
    language = field type.text { default = "en"; };
  };
  implementation =
    { settings, ... }:
    let
      inherit (settings) package language;
      model_file = fetchurl { inherit (settings.model) url hash; };
      program = "${package}/bin/voxtype";
      configuration = toml.generate "config.toml" {
        engine = "whisper";
        state_file = "auto";
        hotkey.enabled = false;
        text.spoken_punctuation = true;
        status.icon_theme = "emoji";
        whisper = {
          model = "${model_file}";
          inherit language;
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
      key_bindings = [
        {
          chord = chord [ "SUPER" ] "T";
          command = "${program} record toggle --clipboard";
        }
        {
          chord = chord [
            "SUPER"
            "SHIFT"
          ] "T";
          command = "${program} record cancel";
        }
      ];
    in
    {
      contributions = [
        (contribution desktop { inherit key_bindings; })
        (contribution ports.preferences {
          programs = [ package ];
          files = [
            {
              path = ".config/voxtype/config.toml";
              source = "${configuration}";
            }
          ];
          session.services.graphical_session = [
            {
              name = "voxtype";
              invocation = invocation program [ "daemon" ];
            }
          ];
        })
      ];
    };
}
