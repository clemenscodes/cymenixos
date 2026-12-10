{ cymenixos, ... }:
let
  inherit (builtins)
    fromJSON
    readFile
    replaceStrings
    toJSON
    toString
    ;
  inherit (packages)
    brightnessctl
    callPackage
    lib
    libappindicator-gtk3
    libdbusmenu-gtk3
    wl-clipboard
    writeShellApplication
    writeText
    wtype
    ;
  inherit (lib) optional;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    process
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports.flavors.session) desktop;
  default_configuration = {
    name = "cymenix";
    directory = "${./foreign_code/cymenix}";
  };
  widgets = structure "quickshell widgets" {
    graphics_load = field type.boolean { default = false; };
    keyboard_switch = field type.boolean { default = false; };
    lighting = field type.boolean { default = false; };
    key_lights = field type.boolean { default = false; };
  };
  widgets_template = readFile ./foreign_code/cymenix/Widgets.qml;
  boolean_text = value: if value then "true" else "false";
  widgets_text =
    stated_widgets:
    replaceStrings
      [
        "@graphics_load@"
        "@keyboard_switch@"
        "@lighting@"
        "@key_lights@"
      ]
      [
        (boolean_text stated_widgets.graphics_load)
        (boolean_text stated_widgets.keyboard_switch)
        (boolean_text stated_widgets.lighting)
        (boolean_text stated_widgets.key_lights)
      ]
      widgets_template;
  configuration = structure "quickshell configuration" {
    name = field type.text { default = default_configuration.name; };
    directory = field type.text { default = default_configuration.directory; };
    notification_service = field (type.enumeration [
      "presence"
      "absence"
    ]) { default = "presence"; };
    widgets = field widgets { default = { }; };
  };
  default_look = fromJSON (readFile ./foreign_code/default_look.json);
  theme_template = readFile ./foreign_code/cymenix/Theme.qml;
  power_menu_template = readFile ./foreign_code/cymenix/PowerMenu.qml;
  locked_command = actions: action: [
    "sh"
    "-c"
    "${actions.lock} && sleep 1 && ${action}"
  ];
  power_commands =
    actions:
    if actions == null then
      {
        lock = [ ];
        logout = [ ];
        suspension = [ ];
        hibernation = [ ];
        restart = [ ];
        shutdown = [ ];
      }
    else
      {
        lock = [ actions.lock ];
        logout = [ actions.logout ];
        suspension = locked_command actions actions.suspension;
        hibernation = locked_command actions actions.hibernation;
        restart = [ actions.restart ];
        shutdown = [ actions.shutdown ];
      };
  power_menu_text =
    actions:
    let
      commands = power_commands actions;
    in
    replaceStrings
      [
        "@lock@"
        "@logout@"
        "@suspension@"
        "@hibernation@"
        "@restart@"
        "@shutdown@"
      ]
      [
        (toJSON commands.lock)
        (toJSON commands.logout)
        (toJSON commands.suspension)
        (toJSON commands.hibernation)
        (toJSON commands.restart)
        (toJSON commands.shutdown)
      ]
      power_menu_template;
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
      (cymenixos.appearance.palette_text palette theme_template);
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
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      theme = theme_concern.value;
      monospace_font_concern = cymenixos.concern {
        port = ports.flavors.appearance.fonts.monospace;
        interface = dependencies.fonts.monospace;
        exception = node.appearance.fonts.monospace;
        path = [
          "appearance"
          "fonts"
          "monospace"
        ];
      };
      monospace_font = monospace_font_concern.value;
      icons_concern = cymenixos.concern {
        port = ports.flavors.appearance.icons;
        interface = dependencies.icons;
        exception = node.appearance.icons;
        path = [
          "appearance"
          "icons"
        ];
      };
      icons = icons_concern.value;
      icons_variables = optional (icons != null) {
        name = "QS_ICON_THEME";
        value = icons.name;
      };
      palette = if theme == null then default_look.palette else theme.palette;
      font = if monospace_font == null then default_look.font else monospace_font;
      theme_file = writeText "Theme.qml" (theme_text palette font);
      login_actions =
        if dependencies.login == null then null else dependencies.login.actions;
      power_menu_file = writeText "PowerMenu.qml" (power_menu_text login_actions);
      widgets_file = writeText "Widgets.qml" (
        widgets_text settings.configuration.widgets
      );
      own_directory = settings.configuration.directory;
      cymenix_presence = own_directory == default_configuration.directory;
      cymenix_directory = callPackage ./panel_configuration {
        source = ./foreign_code/cymenix;
        inherit theme_file power_menu_file widgets_file;
      };
      directory = if cymenix_presence then "${cymenix_directory}" else own_directory;
      inherit (dependencies.mail) synchronizers;
      synchronizer = cymenixos.selection.default_interface synchronizers;
      mailbox_directory =
        if synchronizer == null then "" else synchronizer.mailbox_directory;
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
      night_light_reset = writeShellApplication {
        name = "night-light-reset";
        text = ''
          if ! ${night_light "reset"}; then
            hyprctl hyprsunset identity
            hyprctl hyprsunset gamma 100
          fi
        '';
      };
      reset_binding = {
        chord = night_light_chord "BACKSPACE";
        command = "${night_light_reset}/bin/night-light-reset";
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
      session = {
        services.graphical_session = [ shell_service ];
        variables = icons_variables;
      };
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
      errors =
        theme_concern.errors ++ monospace_font_concern.errors ++ icons_concern.errors;
      interface = { inherit (settings.configuration) notification_service; };
      contributions = [
        (contribution desktop { inherit key_bindings; })
        (contribution ports.preferences {
          inherit programs files session;
        })
      ];
    };
}
