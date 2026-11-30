{ core, platform }:
let
  inherit (builtins)
    filter
    head
    match
    readFile
    ;
  inherit (core.module_system) contribution filling type;
  fixture = import ../../../../../tests/fixture { inherit core platform; };
  quickshell =
    platform.tree.nodes."flavors/session/desktop/panel".adapters.quickshell;
  panel = adapter_settings: {
    adapter = "hyprland";
    panel = {
      adapter = "quickshell";
      adapters.quickshell = adapter_settings;
    };
  };
  panel_instance =
    adapter_settings: extension:
    fixture.instance {
      scope = "session";
      key = "desktop.panel";
      flavor = fixture.desktop_flavor (panel adapter_settings) // extension;
    };
  values =
    adapter_settings: path:
    contribution.values path (panel_instance adapter_settings { }).contributions;
  default_values = values { };
  background_color =
    extension:
    let
      files = contribution.values [
        "files"
      ] (panel_instance { } extension).contributions;
      theme_text = readFile "${(head files).source}/Theme.qml";
    in
    match ".*defaultBg: \"([^\"]*)\".*" theme_text;
  mail_text =
    let
      programs = default_values [ "programs" ];
      mail_presence = program: program.name == "qs-mail";
    in
    (head (filter mail_presence programs)).text;
  entry_path = entry: entry.path;
  argument_text = argument: argument.text;
  service_summary = service: {
    inherit (service) name;
    arguments = map argument_text service.invocation.arguments;
  };
  binding_key = binding: binding.chord.key;
  binding_summary = binding: {
    inherit (binding) repetition;
    key = binding_key binding;
  };
  repetition_presence = binding: binding.repetition == "repeated_activation";
  repeated_bindings = filter repetition_presence (default_values [
    "key_bindings"
  ]);
  settings_errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = quickshell.settings;
        inherit value;
      }
    );
  filled_settings = filling {
    type = quickshell.settings;
    value = { };
  };
in
[
  {
    name = "quickshell places its configuration in the home";
    outcome = map entry_path (default_values [ "files" ]);
    expectation = [ ".config/quickshell/cymenix" ];
  }
  {
    name = "quickshell runs as a service of the graphical session of alice";
    outcome = map service_summary (default_values [
      "session"
      "services"
      "graphical_session"
    ]);
    expectation = [
      {
        name = "quickshell";
        arguments = [
          "-c"
          "cymenix"
        ];
      }
    ];
  }
  {
    name = "quickshell binds the keys of its parts and of its night light";
    outcome = map binding_key (default_values [ "key_bindings" ]);
    expectation = [
      "D"
      "BACKSPACE"
      "N"
      "SEMICOLON"
      "UP"
      "DOWN"
      "LEFT"
      "RIGHT"
      "N"
      "D"
      "BACKSPACE"
    ];
  }
  {
    name = "the keys of the night light that change a level repeat while pressed";
    outcome = map binding_summary repeated_bindings;
    expectation = [
      {
        key = "UP";
        repetition = "repeated_activation";
      }
      {
        key = "DOWN";
        repetition = "repeated_activation";
      }
      {
        key = "LEFT";
        repetition = "repeated_activation";
      }
      {
        key = "RIGHT";
        repetition = "repeated_activation";
      }
    ];
  }
  {
    name = "the package of quickshell is a derivation, never a text";
    outcome = settings_errors { package = "quickshell"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "quickshell names its configuration cymenix by default";
    outcome = filled_settings.configuration.name;
    expectation = "cymenix";
  }
  {
    name = "the name of the configuration names its directory in the home";
    outcome = map entry_path (values { configuration.name = "other"; } [ "files" ]);
    expectation = [ ".config/quickshell/other" ];
  }
  {
    name = "quickshell colors its panel from its default look without a theme";
    outcome = background_color { };
    expectation = [ "#4A3C63" ];
  }
  {
    name = "quickshell colors its panel from the palette of the theme";
    outcome = background_color { appearance.theme.adapter = "catppuccin"; };
    expectation = [ "#24273a" ];
  }
  {
    name = "qs-mail counts no mail where the person has no synchronization of mail";
    outcome = match ".*mailbox_directory=\"\"\n.*" mail_text != null;
    expectation = true;
  }
]
