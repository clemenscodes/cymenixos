{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins)
    fromJSON
    readFile
    replaceStrings
    toString
    ;
  inherit (packages)
    brightnessctl
    callPackage
    libappindicator-gtk3
    libdbusmenu-gtk3
    wl-clipboard
    writeText
    wtype
    ;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (core) process;
  inherit (ports.flavors.session) desktop;
  default_configuration = {
    name = "cymenix";
    directory = "${./foreign_code/cymenix}";
  };
  configuration = structure "quickshell configuration" {
    name = field type.text { default = default_configuration.name; };
    directory = field type.text { default = default_configuration.directory; };
  };
  default_look = fromJSON (readFile ./foreign_code/default_look.json);
  theme_template = readFile ./foreign_code/cymenix/Theme.qml;
  super_binding = key: command: {
    chord = {
      modifiers = [ "SUPER" ];
      inherit key;
    };
    inherit command;
  };
  night_light_chord = key: {
    modifiers = [
      "SUPER"
      "ALT"
    ];
    inherit key;
  };
  theme_text =
    palette: font:
    replaceStrings
      [ "@font_family@" "@font_size@" ]
      [
        font.family
        (toString font.size)
      ]
      (core.appearance.palette_text palette theme_template);
in
adapter {
  port = desktop.panel;
  name = "quickshell";
  receivers = [
    desktop
    ports.preferences
  ];
  settings = structure "quickshell" {
    package = field type.derivation { default = packages.quickshell; };
    configuration = field configuration { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (settings) package;
      inherit (settings.configuration) name;
      theme = core.concern.binding {
        interface = dependencies.theme;
        exception = node.appearance.theme;
      };
      theme_errors = core.concern.errors {
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
        key = ports.flavors.appearance.theme.key;
      };
      monospace_font = core.concern.binding {
        interface = dependencies.monospace_font;
        exception = node.appearance.fonts.monospace;
      };
      monospace_font_errors = core.concern.errors {
        interface = dependencies.monospace_font;
        exception = node.appearance.fonts.monospace;
        path = [
          "appearance"
          "fonts"
          "monospace"
        ];
        key = ports.flavors.appearance.fonts.monospace.key;
      };
      palette = if theme == null then default_look.palette else theme.palette;
      font = if monospace_font == null then default_look.font else monospace_font;
      theme_file = writeText "Theme.qml" (theme_text palette font);
      own_directory = settings.configuration.directory;
      cymenix_presence = own_directory == default_configuration.directory;
      cymenix_directory = callPackage ./panel_configuration {
        source = ./foreign_code/cymenix;
        inherit theme_file;
      };
      directory = if cymenix_presence then "${cymenix_directory}" else own_directory;
      synchronization = dependencies.mail_synchronization;
      mailbox_directory =
        if synchronization == null then "" else synchronization.mailbox_directory;
      mail_count = callPackage ./mail_count { inherit mailbox_directory; };
      shell_command = "${package}/bin/qs";
      request = target: "${shell_command} -c ${name} ipc call ${target} toggle";
      night_light =
        function: "${shell_command} ipc -c ${name} call nightlight ${function}";
      night_light_binding = key: function: repetition: {
        chord = night_light_chord key;
        command = night_light function;
        inherit repetition;
      };
      level_binding =
        key: function: night_light_binding key function "repeated_activation";
      switch_binding =
        key: function: night_light_binding key function "single_activation";
      reset_binding = {
        chord = night_light_chord "BACKSPACE";
        command = night_light "reset";
      };
      key_bindings = [
        (super_binding "D" (request "launcher"))
        (super_binding "BACKSPACE" (request "powermenu"))
        (super_binding "N" (request "notifs"))
        (super_binding "SEMICOLON" (request "emoji"))
        (level_binding "UP" "brighter")
        (level_binding "DOWN" "darker")
        (level_binding "LEFT" "warmer")
        (level_binding "RIGHT" "cooler")
        (switch_binding "N" "toggleWarm")
        (switch_binding "D" "displayOff")
        reset_binding
      ];
      shell_service = {
        name = "quickshell";
        invocation = process.invocation shell_command [
          "-c"
          name
        ];
      };
      session.services.graphical_session = [ shell_service ];
      programs = [
        package
        libappindicator-gtk3
        libdbusmenu-gtk3
        brightnessctl
        wtype
        wl-clipboard
        mail_count
      ];
      files = [
        {
          path = ".config/quickshell/${name}";
          source = directory;
        }
      ];
    in
    {
      errors = theme_errors ++ monospace_font_errors;
      contributions = [
        (contribution desktop { inherit key_bindings; })
        (contribution ports.preferences {
          inherit programs files session;
        })
      ];
    };
}
