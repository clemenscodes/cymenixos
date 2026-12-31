{ cymenixos, ... }:
let
  inherit (builtins)
    attrValues
    concatMap
    concatStringsSep
    elem
    filter
    fromJSON
    head
    mapAttrs
    readFile
    replaceStrings
    toJSON
    toString
    ;
  inherit (packages)
    callPackage
    coreutils
    lib
    libnotify
    libappindicator-gtk3
    libdbusmenu-gtk3
    procps
    wl-clipboard
    writeShellApplication
    writeText
    wtype
    ;
  inherit (lib)
    escapeShellArg
    fixedWidthNumber
    getAttrFromPath
    getExe
    optional
    optionals
    ;
  inherit (cymenixos)
    adapter
    packages
    ports
    process
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports.flavors.session) desktop;
  inherit (ports.flavors) applications hardware;
  inherit (cymenixos.process.structures) duration;
  default_configuration = {
    name = "cymenix";
    directory = "${./foreign_code/cymenix}";
  };
  widgets = structure "quickshell widgets" {
    graphics_load = field type.boolean { default = false; };
    keyboard_switch = field type.boolean { default = false; };
    lighting = field type.boolean { default = false; };
  };
  singleton_text =
    properties:
    let
      property_line =
        property:
        "    readonly property ${property.type} ${property.name}: ${property.value}";
      lines = [
        "pragma Singleton"
        "import QtQuick"
        ""
        "QtObject {"
      ]
      ++ map property_line properties
      ++ [ "}" ];
    in
    concatStringsSep "\n" lines + "\n";
  boolean_property = name: value: {
    type = "bool";
    inherit name;
    value = toJSON value;
  };
  command_property = name: command: {
    type = "var";
    inherit name;
    value = toJSON command;
  };
  widgets_text =
    stated_widgets:
    singleton_text [
      (boolean_property "graphicsLoad" stated_widgets.graphics_load)
      (boolean_property "keyboardSwitch" stated_widgets.keyboard_switch)
      (boolean_property "lighting" stated_widgets.lighting)
      (boolean_property "audio" stated_widgets.audio)
    ];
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
  inherit (cymenixos.linux.structures) channels;
  protocols = structure "quickshell protocols" {
    control =
      field (type.list cymenixos.linux.structures.desktop.control_protocols)
        {
          default = [ "hyprland_socket" ];
        };
    audio = field channels.audio.fields.protocols.type {
      default = [ "pipewire" ];
    };
  };
  audio_error =
    protocol:
    cymenixos.error.mismatch.type {
      path = [
        "configuration"
        "protocols"
        "audio"
      ];
      expectation = "a sound server of the protocol ${protocol}, which quickshell speaks";
      finding = "a sound server without it";
    };
  offer_protocols = offer: offer.value.protocols;
  configuration = structure "quickshell configuration" {
    name = field type.text { default = default_configuration.name; };
    directory = field type.text { default = default_configuration.directory; };
    notification_service = field type.boolean { default = true; };
    widgets = field widgets { default = { }; };
    intervals = field intervals { default = { }; };
    geometry = field geometry { default = { }; };
    animation = field animation { default = { }; };
    launcher = field launcher { default = { }; };
    protocols = field protocols { default = { }; };
  };
  default_look = fromJSON (readFile ./foreign_code/default_look.json);
  hour_cycle_formats = {
    twelve_hour_cycle = "h:mm AP";
    twenty_four_hour_cycle = "HH:mm";
  };
  theme_template = readFile ./foreign_code/cymenix/Theme.qml;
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
  commands_text =
    actions: lock:
    let
      commands = power_commands actions lock;
    in
    singleton_text (attrValues (mapAttrs command_property commands));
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
    if loads == [ ] then null else [ (head loads).commands.load ];
  notification_probe =
    cymenixos.tree.families."flavors/session/desktop/notification_probe";
  probe = name: program: expectation: {
    inherit name expectation;
    invocation = process.invocation (getExe program) [ ];
  };
  panel_probes =
    account: configuration_name: service_presence:
    let
      account_text = escapeShellArg account;
      panel_pattern = "quickshell.*${configuration_name}";
      panel_program = writeShellApplication {
        name = "quickshell-panel-probe";
        runtimeInputs = [ procps ];
        text = ''
          pgrep --quiet --uid ${account_text} --full ${escapeShellArg panel_pattern}
        '';
      };
    in
    [ (probe "panel" panel_program "quickshell running for ${account}") ]
    ++ optionals service_presence (
      notification_probe.probes {
        inherit account;
        service_name = "panel";
        owner_pattern = panel_pattern;
      }
    );
in
adapter {
  port = desktop.panel;
  name = "quickshell";
  kernel_interfaces = [ "linux" ];
  dependencies = {
    applications = {
      dictation = type.option (type.adapter applications.dictation);
      opening = type.option (type.adapter applications.associations.opening);
    };
    hardware = {
      graphics = type.map (type.adapter hardware.graphics);
      keyboards = type.map (type.adapter hardware.peripherals.input.keyboards);
      lighting = type.map (type.adapter hardware.peripherals.lighting);
    };
    realizations.audio = type.realizations "audio" channels.audio;
  };
  realizations = [
    "desktop"
    "home"
    "notifications"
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
      entries,
      ...
    }:
    let
      inherit (settings) package;
      inherit (settings.configuration) name;
      probes =
        panel_probes entries.user name
          settings.configuration.notification_service;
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
      commands_file = writeText "Commands.qml" (
        commands_text login_actions node.power_menu.lock
      );
      inherit (dependencies) audio;
      light = dependencies.night_light;
      inherit (dependencies) backlight;
      battery_device =
        if dependencies.battery == null then null else dependencies.battery.device;
      backlight_commands =
        if backlight == null then
          null
        else
          {
            level = [ backlight.commands.level ];
            setting = [ backlight.commands.setting ];
          };
      inherit (dependencies.applications) dictation opening;
      link_program = if opening == null then null else opening.program;
      inherit (cymenixos.selection) default_interface;
      mail_client = default_interface dependencies.mail.clients;
      client_command =
        if node.mail.client != null then
          node.mail.client
        else if mail_client == null then
          null
        else
          [
            "sh"
            "-c"
            mail_client.application.command
          ];
      mixer_command =
        if node.audio.mixer != null then
          node.audio.mixer
        else if audio == null || audio.mixer == null then
          null
        else
          [ audio.mixer.command ];
      dictation_status =
        if dictation == null then null else invocation_command dictation.status;
      keyboard = default_interface dependencies.hardware.keyboards;
      keyboard_profiles =
        if keyboard == null then null else keyboard.commands.profiles;
      lighting = default_interface dependencies.hardware.lighting;
      lighting_commands =
        if lighting == null then
          null
        else
          {
            inherit (lighting.commands) status brightness;
            toggle = lighting.commands.toggling;
          };
      load_command = graphics_load dependencies.hardware.graphics;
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
        audio = audio != null;
      };
      widgets_file = writeText "Widgets.qml" (widgets_text stated_widgets);
      panel_settings = {
        chords = {
          power_menu = chord_text node.chords.power_menu;
          night_light.reset = chord_text node.night_light.chords.reset;
        };
        night_light =
          if light == null then
            null
          else
            {
              inherit (light) temperature brightness;
              commands = mapAttrs (_: program: [ program ]) light.commands;
            };
        backlight = backlight_commands;
        battery = node.battery // {
          device = battery_device;
        };
        inherit (node)
          temperature
          power_supply
          taskbar
          ;
        notifications = node.notifications // {
          position = {
            horizontal = node.notifications.position.horizontal_alignment;
            vertical = node.notifications.position.vertical_alignment;
          };
          expiry = {
            low = node.notifications.expiry.low_urgency;
            normal = node.notifications.expiry.normal_urgency;
            critical = node.notifications.expiry.critical_urgency;
          };
        };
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
        links.program = link_program;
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
          commands_file
          widgets_file
          settings_file
          ;
      };
      directory = if cymenix_presence then "${cymenix_directory}" else own_directory;
      synchronization_mailbox = synchronization: {
        directory = synchronization.mailbox_directory;
        inherit (synchronization) announcement;
      };
      received_mailboxes = map synchronization_mailbox (
        attrValues dependencies.mail.synchronization
      );
      silent_mailbox = mailbox: mailbox // { announcement = null; };
      mailboxes =
        if service_presence then
          received_mailboxes
        else
          map silent_mailbox received_mailboxes;
      mail_count = callPackage ./mail_count {
        inherit mailboxes;
        inherit (notification_service) sender;
      };
      shell_command = "${package}/bin/qs";
      request = target: "${shell_command} -c ${name} ipc call ${target} toggle";
      night_light =
        function: "${shell_command} ipc -c ${name} call nightlight ${function}";
      binding = chord: command: repetition: {
        inherit chord command repetition;
      };
      request_binding = chord: target: binding chord (request target) false;
      level_binding = chord: function: binding chord (night_light function) true;
      switch_binding = chord: function: binding chord (night_light function) false;
      inherit (node) chords;
      night_light_chords = node.night_light.chords;
      night_light_reset = writeShellApplication {
        name = "night-light-reset";
        text = ''
          if ! ${night_light "reset"}; then
            ${light.commands.identity}
            ${light.commands.brightness} 100
          fi
        '';
      };
      reset_binding =
        binding night_light_chords.reset "${night_light_reset}/bin/night-light-reset"
          false;
      light_presence = light != null;
      light_bindings = optionals light_presence [
        (level_binding night_light_chords.brightness.increment "brighter")
        (level_binding night_light_chords.brightness.decrement "darker")
        (level_binding night_light_chords.temperature.decrement "warmer")
        (level_binding night_light_chords.temperature.increment "cooler")
        (switch_binding night_light_chords.warmth "toggleWarm")
      ];
      reset_bindings = optional light_presence reset_binding;
      bindings = [
        (request_binding chords.launcher "launcher")
        (request_binding chords.power_menu "powermenu")
        (request_binding chords.notification_center "notifs")
        (request_binding chords.emoji_picker "emoji")
      ]
      ++ light_bindings
      ++ [ (switch_binding night_light_chords.display "displayOff") ]
      ++ reset_bindings;
      key_bindings = filter chord_presence bindings;
      shell_arguments = [
        "-c"
        name
      ];
      variable_assignment = variable: "${variable.name}=${variable.value}";
      cursor_assignments = map variable_assignment cursor.session_variables;
      cursor_arguments = cursor_assignments ++ [ shell_command ];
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
      service_presence = configuration.notification_service;
      notification_service = {
        sender = "${libnotify}/bin/notify-send";
      };
      center_presence = dependencies.notifications != null;
      served_protocols = concatMap offer_protocols dependencies.realizations.audio;
      protocol_absence = protocol: !(elem protocol served_protocols);
      absent_protocols = filter protocol_absence configuration.protocols.audio;
      audio_errors = optionals (dependencies.audio != null) (
        map audio_error absent_protocols
      );
      service_errors = optional (service_presence && center_presence) (
        cymenixos.error.collision.notification_service {
          path = [
            "configuration"
            "notification_service"
          ];
          inherit (desktop.notifications) key;
        }
      );
    in
    {
      errors = concatMap concern_errors concerns ++ service_errors ++ audio_errors;
      interface = {
        notifications = if service_presence then notification_service else null;
        tray = true;
        inherit key_bindings;
        realization = {
          desktop = [ { control_protocols = configuration.protocols.control; } ];
          home = [
            {
              inherit
                programs
                files
                session
                probes
                ;
            }
          ];
          notifications = optional service_presence notification_service;
        };
      };
    };
}
