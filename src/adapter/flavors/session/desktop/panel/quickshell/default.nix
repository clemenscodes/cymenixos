{ cymenixos, ... }:
let
  inherit (builtins)
    attrValues
    concatMap
    concatStringsSep
    filter
    fromJSON
    head
    readFile
    replaceStrings
    toJSON
    toString
    ;
  inherit (packages)
    brightnessctl
    callPackage
    coreutils
    lib
    libnotify
    libappindicator-gtk3
    libdbusmenu-gtk3
    wl-clipboard
    writeShellApplication
    writeText
    wtype
    xdg-utils
    ;
  inherit (lib) fixedWidthNumber getAttrFromPath optional;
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
  inherit (cymenixos.process.structures) duration;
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
  duration_field =
    milliseconds: field duration { default = { inherit milliseconds; }; };
  statistics_intervals = structure "quickshell statistics intervals" {
    kernel = duration_field 1000;
    discovery = duration_field 30000;
  };
  intervals = structure "quickshell intervals" {
    mail = duration_field 5000;
    statistics = field statistics_intervals { default = { }; };
    battery = duration_field 10000;
    backlight = duration_field 2000;
    clock = duration_field 5000;
    graphics_load = duration_field 5000;
    keyboard_switch = duration_field 1000;
    lighting = duration_field 5000;
    key_lights = duration_field 5000;
  };
  integer_field = value: field type.integer { default = value; };
  bar_geometry = structure "quickshell bar geometry" {
    height = integer_field 60;
    margin = integer_field 12;
  };
  pill_geometry = structure "quickshell pill geometry" {
    height = integer_field 44;
    radius = field (type.option type.integer) { default = null; };
    inner_radius = integer_field 8;
    spacing = integer_field 4;
    padding = integer_field 14;
  };
  geometry = structure "quickshell geometry" {
    bar = field bar_geometry { default = { }; };
    pill = field pill_geometry { default = { }; };
  };
  animation = structure "quickshell animation" {
    fade = duration_field 300;
    slide = duration_field 150;
  };
  launcher = structure "quickshell launcher" {
    icon = field type.text { default = "start-here"; };
  };
  configuration = structure "quickshell configuration" {
    name = field type.text { default = default_configuration.name; };
    directory = field type.text { default = default_configuration.directory; };
    notification_service = field (type.enumeration [
      "presence"
      "absence"
    ]) { default = "presence"; };
    widgets = field widgets { default = { }; };
    intervals = field intervals { default = { }; };
    geometry = field geometry { default = { }; };
    animation = field animation { default = { }; };
    launcher = field launcher { default = { }; };
  };
  default_look = fromJSON (readFile ./foreign_code/default_look.json);
  hour_cycle_formats = {
    twelve_hour_cycle = "h:mm AP";
    twenty_four_hour_cycle = "HH:mm";
  };
  theme_template = readFile ./foreign_code/cymenix/Theme.qml;
  power_menu_template = readFile ./foreign_code/cymenix/PowerMenu.qml;
  settings_template = readFile ./foreign_code/cymenix/Settings.qml;
  seconds_text =
    delay:
    let
      inherit (delay) milliseconds;
      whole_seconds = milliseconds / 1000;
      remainder = milliseconds - whole_seconds * 1000;
    in
    "${toString whole_seconds}.${fixedWidthNumber 3 remainder}";
  suspension_command =
    actions: lock: action:
    if lock == null then
      [ action ]
    else
      [
        "sh"
        "-c"
        "${actions.lock} && sleep ${seconds_text lock.delay} && ${action}"
      ];
  power_commands =
    actions: lock:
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
        suspension = suspension_command actions lock actions.suspension;
        hibernation = suspension_command actions lock actions.hibernation;
        restart = [ actions.restart ];
        shutdown = [ actions.shutdown ];
      };
  power_menu_text =
    actions: lock:
    let
      commands = power_commands actions lock;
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
  chord_text =
    chord:
    if chord == null then
      null
    else
      concatStringsSep "+" (chord.modifiers ++ [ chord.key ]);
  chord_presence = binding: binding.chord != null;
  theme_text =
    palette: fonts: pill_radius: configuration:
    let
      inherit (configuration.geometry) bar pill;
    in
    replaceStrings
      [
        "@font_family@"
        "@font_size@"
        "@text_family@"
        "@text_size@"
        "@symbol_family@"
        "@bar_height@"
        "@bar_margin@"
        "@pill_height@"
        "@pill_radius@"
        "@pill_inner_radius@"
        "@pill_spacing@"
        "@pill_padding@"
        "@fade@"
        "@slide@"
      ]
      (map toString [
        fonts.monospace.family
        fonts.monospace.size
        fonts.text.family
        fonts.text.size
        fonts.symbols.family
        bar.height
        bar.margin
        pill.height
        pill_radius
        pill.inner_radius
        pill.spacing
        pill.padding
        configuration.animation.fade.milliseconds
        configuration.animation.slide.milliseconds
      ])
      (cymenixos.appearance.palette_text palette theme_template);
  settings_text =
    panel: replaceStrings [ "@panel@" ] [ (toJSON panel) ] settings_template;
  invocation_command =
    invocation:
    let
      argument_text = argument: argument.text;
    in
    [ invocation.program ] ++ map argument_text invocation.arguments;
  load_presence = interface: interface.commands.load != null;
  graphics_load =
    graphics:
    let
      loads = filter load_presence (attrValues graphics);
    in
    if loads == [ ] then null else (head loads).commands.load;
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
      concern =
        port: interface: path:
        cymenixos.concern {
          inherit port interface path;
          exception = getAttrFromPath path node;
        };
      inherit (ports.flavors) appearance;
      theme_concern = concern appearance.theme dependencies.theme [
        "appearance"
        "theme"
      ];
      theme = theme_concern.value;
      font_concern =
        use:
        concern appearance.fonts.${use} dependencies.fonts.${use} [
          "appearance"
          "fonts"
          use
        ];
      monospace_font_concern = font_concern "monospace";
      text_font_concern = font_concern "text";
      symbols_font_concern = font_concern "symbols";
      icons_concern = concern appearance.icons dependencies.icons [
        "appearance"
        "icons"
      ];
      icons = icons_concern.value;
      cursor_concern = concern appearance.cursor dependencies.cursor [
        "appearance"
        "cursor"
      ];
      cursor = cursor_concern.value;
      region_concern = concern ports.flavors.region dependencies.region [ "region" ];
      region = region_concern.value;
      icons_variables = optional (icons != null) {
        name = "QS_ICON_THEME";
        value = icons.name;
      };
      palette = if theme == null then default_look.palette else theme.palette;
      theme_radius = if theme == null then null else theme.shape.corner_radius;
      shape_radius =
        if theme_radius == null then default_look.shape.corner_radius else theme_radius;
      stated_radius = configuration.geometry.pill.radius;
      pill_radius = if stated_radius == null then shape_radius else stated_radius;
      monospace_font =
        if monospace_font_concern.value == null then
          default_look.font
        else
          monospace_font_concern.value;
      text_font =
        if text_font_concern.value == null then
          monospace_font
        else
          text_font_concern.value;
      symbols_family =
        if symbols_font_concern.value == null then
          ""
        else
          symbols_font_concern.value.family;
      fonts = {
        monospace = monospace_font;
        text = text_font;
        symbols.family = symbols_family;
      };
      inherit (settings) configuration;
      theme_file = writeText "Theme.qml" (
        theme_text palette fonts pill_radius configuration
      );
      login_actions =
        if dependencies.login == null then null else dependencies.login.actions;
      power_menu_file = writeText "PowerMenu.qml" (
        power_menu_text login_actions node.power_menu.lock
      );
      inherit (dependencies) audio dictation hardware;
      inherit (cymenixos.selection) default_interface;
      mail_client = default_interface dependencies.mail.clients;
      client_command =
        if node.mail.client != null then
          node.mail.client
        else if mail_client == null then
          null
        else
          mail_client.application.command;
      mixer_command =
        if node.audio.mixer != null then
          node.audio.mixer
        else if audio == null || audio.mixer == null then
          null
        else
          audio.mixer.command;
      dictation_status =
        if dictation == null then null else invocation_command dictation.status;
      keyboard = default_interface hardware.keyboards;
      keyboard_profiles =
        if keyboard == null then null else keyboard.commands.profiles;
      lighting = default_interface hardware.lighting;
      lighting_commands = if lighting == null then null else lighting.commands;
      load_command = graphics_load hardware.graphics;
      clock_locale = if region == null then null else region.formats.time;
      hour_cycle = if region == null then null else region.clock.hour_cycle;
      cycle_time =
        if hour_cycle == null then null else hour_cycle_formats.${hour_cycle};
      clock_time = if node.clock.time == null then cycle_time else node.clock.time;
      inherit (configuration) widgets;
      stated_widgets = {
        graphics_load = widgets.graphics_load && load_command != null;
        keyboard_switch = widgets.keyboard_switch && keyboard_profiles != null;
        lighting = widgets.lighting && lighting_commands != null;
        inherit (widgets) key_lights;
      };
      widgets_file = writeText "Widgets.qml" (widgets_text stated_widgets);
      panel_settings = {
        chords = {
          power_menu = chord_text node.chords.power_menu;
          night_light.reset = chord_text node.night_light.chords.reset;
        };
        night_light = { inherit (node.night_light) temperature brightness; };
        inherit (node)
          battery
          temperature
          power_supply
          taskbar
          notifications
          ;
        clock = node.clock // {
          time = clock_time;
          locale = clock_locale;
        };
        mail.client = client_command;
        audio.mixer = mixer_command;
        graphics_load = {
          inherit (node.graphics_load) monitor;
          load = load_command;
        };
        keyboards.profiles = keyboard_profiles;
        lighting = lighting_commands;
        links.program = "${xdg-utils}/bin/xdg-open";
        inherit (configuration) intervals launcher;
        dictation.status = dictation_status;
      };
      settings_file = writeText "Settings.qml" (settings_text panel_settings);
      own_directory = configuration.directory;
      cymenix_presence = own_directory == default_configuration.directory;
      cymenix_directory = callPackage ./panel_configuration {
        source = ./foreign_code/cymenix;
        inherit
          theme_file
          power_menu_file
          widgets_file
          settings_file
          ;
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
      binding = chord: command: repetition: {
        inherit chord command repetition;
      };
      request_binding =
        chord: target: binding chord (request target) "single_activation";
      level_binding =
        chord: function: binding chord (night_light function) "repeated_activation";
      switch_binding =
        chord: function: binding chord (night_light function) "single_activation";
      inherit (node) chords;
      night_light_chords = node.night_light.chords;
      night_light_reset = writeShellApplication {
        name = "night-light-reset";
        text = ''
          if ! ${night_light "reset"}; then
            hyprctl hyprsunset identity
            hyprctl hyprsunset gamma 100
          fi
        '';
      };
      reset_binding =
        binding night_light_chords.reset "${night_light_reset}/bin/night-light-reset"
          "single_activation";
      bindings = [
        (request_binding chords.launcher "launcher")
        (request_binding chords.power_menu "powermenu")
        (request_binding chords.notification_center "notifs")
        (request_binding chords.emoji_picker "emoji")
        (level_binding night_light_chords.brightness.increase "brighter")
        (level_binding night_light_chords.brightness.decrease "darker")
        (level_binding night_light_chords.temperature.decrease "warmer")
        (level_binding night_light_chords.temperature.increase "cooler")
        (switch_binding night_light_chords.warmth "toggleWarm")
        (switch_binding night_light_chords.display "displayOff")
        reset_binding
      ];
      key_bindings = filter chord_presence bindings;
      shell_arguments = [
        "-c"
        name
      ];
      cursor_arguments = [
        "XCURSOR_THEME=${cursor.name}"
        "XCURSOR_SIZE=${toString cursor.size}"
        shell_command
      ];
      shell_invocation =
        if cursor == null then
          process.invocation shell_command shell_arguments
        else
          process.invocation "${coreutils}/bin/env" (cursor_arguments ++ shell_arguments);
      shell_service = {
        name = "quickshell";
        invocation = shell_invocation;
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
      concerns = [
        theme_concern
        monospace_font_concern
        text_font_concern
        symbols_font_concern
        icons_concern
        cursor_concern
        region_concern
      ];
      concern_errors = stated_concern: stated_concern.errors;
      service_presence = configuration.notification_service == "presence";
      notification_service = {
        sender = "${libnotify}/bin/notify-send";
      };
    in
    {
      errors = concatMap concern_errors concerns;
      interface = {
        notifications = if service_presence then notification_service else null;
        tray = "presence";
      };
      contributions = [
        (contribution desktop { inherit key_bindings; })
        (contribution ports.preferences {
          inherit programs files session;
        })
      ];
    };
}
