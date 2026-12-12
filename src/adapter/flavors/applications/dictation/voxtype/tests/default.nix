{ cymenixos, ... }:
let
  inherit (builtins) filter head;
  inherit (cymenixos) filling;
  node = cymenixos.tree.nodes."flavors/applications/dictation";
  inherit (node.adapters) voxtype;
  settings = filling {
    type = voxtype.settings;
    value = { };
  };
  outcome = voxtype.implementation {
    node = { };
    inherit settings;
    contributions = [ ];
    dependencies = { };
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  receiver_key = contribution: contribution.receiver.key;
  received_value =
    key:
    let
      receiver_match = contribution: receiver_key contribution == key;
    in
    (head (filter receiver_match outcome.contributions)).value;
  preferences = received_value "preferences.(user)";
  desktop = received_value "flavors.(flavor).session.desktop";
  argument_text = argument: argument.text;
  service = head preferences.session.services.graphical_session;
  binding_chord = binding: binding.chord;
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
    name = "voxtype transcribes with large-v3-turbo in English by default, built with Vulkan";
    outcome = {
      inherit (settings) language;
      model = settings.model.url;
      vulkan = builtins.elem "gpu-vulkan" settings.package.buildFeatures;
    };
    expectation = {
      language = "en";
      model = "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-large-v3-turbo.bin";
      vulkan = true;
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
    name = "voxtype binds the start and the end of a recording and its cancellation";
    outcome = map binding_chord desktop.key_bindings;
    expectation = [
      {
        modifiers = [ "SUPER" ];
        key = "T";
      }
      {
        modifiers = [
          "SUPER"
          "SHIFT"
        ];
        key = "T";
      }
    ];
  }
  {
    name = "voxtype places its configuration below the configuration of the person";
    outcome = map (file: file.path) preferences.files;
    expectation = [ ".config/voxtype/config.toml" ];
  }
]
