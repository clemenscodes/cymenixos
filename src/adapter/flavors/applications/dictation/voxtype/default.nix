{ cymenixos, ... }:
let
  inherit (cymenixos.packages)
    fetchurl
    formats
    lib
    voxtype
    ;
  inherit (cymenixos)
    adapter
    contribution
    ports
    structure
    type
    ;
  inherit (builtins)
    any
    attrValues
    filter
    ;
  inherit (lib) filterAttrsRecursive;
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
  vulkan_presence = device: device.vulkan == "presence";
  graphics_package =
    graphics:
    if any vulkan_presence (attrValues graphics) then graphics_voxtype else voxtype;
  region_language =
    stated_language: region:
    if stated_language != null then
      stated_language
    else if region != null then
      region.language.code
    else
      null;
  toml = formats.toml { };
  output_modes = {
    clipboard = "clipboard";
    typing = "type";
    pasting = "paste";
  };
  output_mode = target: if target == null then null else output_modes.${target};
  switch_value =
    presence: if presence == null then null else presence == "presence";
  value_presence = _: value: value != null;
  chord_presence = binding: binding.chord != null;
in
adapter {
  port = ports.flavors.applications.dictation;
  name = "voxtype";
  receivers = [
    desktop
    ports.preferences
  ];
  settings = structure "voxtype" {
    package = field (type.option type.derivation) { default = null; };
    model = field model { default = turbo_model; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (node) notifications transcription;
      package =
        if settings.package == null then
          graphics_package dependencies.graphics
        else
          settings.package;
      region_concern = cymenixos.concern {
        port = ports.flavors.region;
        interface = dependencies.region;
        exception = node.region;
        path = [ "region" ];
      };
      language = region_language node.language region_concern.value;
      model_file = fetchurl { inherit (settings.model) url hash; };
      program = "${package}/bin/voxtype";
      configuration_value = {
        engine = "whisper";
        state_file = "auto";
        hotkey.enabled = false;
        text.spoken_punctuation = switch_value transcription.punctuation;
        whisper = {
          model = "${model_file}";
          inherit language;
          translate = switch_value transcription.translation;
        };
        output = {
          mode = output_mode node.output.target;
          notification = {
            on_recording_start = switch_value notifications.start;
            on_recording_stop = switch_value notifications.stop;
            on_transcription = switch_value notifications.transcription;
          };
        };
      };
      configuration = toml.generate "config.toml" (
        filterAttrsRecursive value_presence configuration_value
      );
      chord_bindings = [
        {
          chord = node.chords.toggle;
          command = "${program} record toggle";
        }
        {
          chord = node.chords.cancellation;
          command = "${program} record cancel";
        }
      ];
      key_bindings = filter chord_presence chord_bindings;
    in
    {
      inherit (region_concern) errors;
      interface.status = invocation program [
        "status"
        "--follow"
        "--format"
        "json"
      ];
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
