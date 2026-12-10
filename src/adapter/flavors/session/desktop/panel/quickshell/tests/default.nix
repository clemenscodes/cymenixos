{ cymenixos, platform, ... }:
let
  inherit (builtins)
    filter
    fromJSON
    head
    match
    readFile
    replaceStrings
    storeDir
    toJSON
    toString
    ;
  inherit (cymenixos.packages) callPackage writeText;
  inherit (cymenixos)
    contribution
    filling
    type
    ;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  quickshell =
    cymenixos.tree.nodes."flavors/session/desktop/panel".adapters.quickshell;
  panel = adapter_settings: {
    adapter = "hyprland";
    panel = {
      adapter = [ "quickshell" ];
      adapters.quickshell = adapter_settings;
    };
  };
  panel_instance =
    adapter_settings: extension:
    fixture.instance {
      scope = "session";
      key = "desktop.panel.adapters.quickshell";
      flavor = fixture.desktop_flavor (panel adapter_settings) // extension;
    };
  values =
    adapter_settings: path:
    contribution.values path (panel_instance adapter_settings { }).contributions;
  default_values = values { };
  panel_source =
    extension:
    let
      files = contribution.values [
        "files"
      ] (panel_instance { } extension).contributions;
    in
    (head files).source;
  login_assembly = fixture.machine {
    flavor = fixture.desktop_flavor (panel { });
  };
  login_key = "flavors.console.session.login";
  login_actions = login_assembly.outcome.interfaces.${login_key}.actions;
  default_look = fromJSON (readFile ../foreign_code/default_look.json);
  theme_template = readFile ../foreign_code/cymenix/Theme.qml;
  theme_text =
    palette:
    replaceStrings
      [ "@font_family@" "@font_size@" ]
      [
        default_look.font.family
        (toString default_look.font.size)
      ]
      (cymenixos.appearance.palette_text palette theme_template);
  background_color =
    palette: match ".*defaultBg: \"([^\"]*)\".*" (theme_text palette);
  locked_command = action: [
    "sh"
    "-c"
    "${login_actions.lock} && sleep 1 && ${action}"
  ];
  power_commands = [
    [ login_actions.lock ]
    [ login_actions.logout ]
    (locked_command login_actions.suspension)
    (locked_command login_actions.hibernation)
    [ login_actions.restart ]
    [ login_actions.shutdown ]
  ];
  power_menu_text = replaceStrings [
    "@lock@"
    "@logout@"
    "@suspension@"
    "@hibernation@"
    "@restart@"
    "@shutdown@"
  ] (map toJSON power_commands) (readFile ../foreign_code/cymenix/PowerMenu.qml);
  panel_directory =
    palette:
    callPackage ../panel_configuration {
      source = ../foreign_code/cymenix;
      theme_file = writeText "Theme.qml" (theme_text palette);
      power_menu_file = writeText "PowerMenu.qml" power_menu_text;
      widgets_file = writeText "Widgets.qml" (
        replaceStrings
          [
            "@graphics_load@"
            "@keyboard_switch@"
            "@lighting@"
            "@key_lights@"
          ]
          [
            "false"
            "false"
            "false"
            "false"
          ]
          (readFile ../foreign_code/cymenix/Widgets.qml)
      );
    };
  theme_adapter =
    cymenixos.tree.nodes."flavors/appearance/theme".adapters.catppuccin;
  theme_settings = filling {
    type = theme_adapter.settings;
    value = { };
  };
  flavor_palette =
    (theme_adapter.implementation { settings = theme_settings; }).interface.palette;
  restart_program = "${storeDir}/[a-z0-9]+-session-restart/bin/session-restart";
  variable_summary = variable: { inherit (variable) name value; };
  session_variables =
    extension:
    map variable_summary (
      contribution.values [
        "session"
        "variables"
      ] (panel_instance { } extension).contributions
    );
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
  reset_presence =
    binding:
    binding.chord.key == "BACKSPACE"
    &&
      binding.chord.modifiers == [
        "SUPER"
        "ALT"
      ];
  reset_command =
    (head (filter reset_presence (default_values [ "key_bindings" ]))).command;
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
    name = "the neutral light resets hyprsunset itself where quickshell is down";
    outcome = match ".*/bin/night-light-reset" reset_command != null;
    expectation = true;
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
    outcome = {
      directory = panel_source { };
      background = background_color default_look.palette;
    };
    expectation = {
      directory = "${panel_directory default_look.palette}";
      background = [ "#4A3C63" ];
    };
  }
  {
    name = "the menu of the tray takes its colors and its font from the theme";
    outcome = match ".*(\"#[0-9a-fA-F]{3}|pixelSize: [0-9]).*" (
      readFile ../foreign_code/cymenix/TrayMenu.qml
    );
    expectation = null;
  }
  {
    name = "quickshell colors its panel from the palette of the theme";
    outcome = {
      directory = panel_source { appearance.theme.adapter = "catppuccin"; };
      background = background_color flavor_palette;
    };
    expectation = {
      directory = "${panel_directory flavor_palette}";
      background = [ "#24273a" ];
    };
  }
  {
    name = "quickshell names no theme of icons where the person has no icons";
    outcome = session_variables { };
    expectation = [ ];
  }
  {
    name = "quickshell names the theme of icons of the appearance";
    outcome = session_variables { appearance.icons.adapter = "papirus"; };
    expectation = [
      {
        name = "QS_ICON_THEME";
        value = "Papirus-Dark";
      }
    ];
  }
  {
    name = "the configuration cymenix names no theme of icons of its own";
    outcome = match ".*pragma IconTheme.*" (
      readFile ../foreign_code/cymenix/shell.qml
    );
    expectation = null;
  }
  {
    name = "qs-mail counts no mail where the person has no synchronization of mail";
    outcome = match ".*mailbox_directory=\"\"\n.*" mail_text != null;
    expectation = true;
  }
  {
    name = "the configuration cymenix states that the panel serves the notifications";
    outcome = (panel_instance { } { }).interface.notification_service;
    expectation = "presence";
  }
  {
    name = "the power menu restarts through the program restart of the login";
    outcome = {
      directory = panel_source { };
      restart = match restart_program login_actions.restart != null;
    };
    expectation = {
      directory = "${panel_directory default_look.palette}";
      restart = true;
    };
  }
  {
    name = "a configuration that serves no notifications states their absence";
    outcome =
      (panel_instance {
        configuration.notification_service = "absence";
      } { }).interface.notification_service;
    expectation = "absence";
  }
]
