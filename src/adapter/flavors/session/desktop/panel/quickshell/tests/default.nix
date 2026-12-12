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
  inherit (cymenixos.packages)
    callPackage
    pavucontrol
    writeText
    xdg-utils
    ;
  inherit (cymenixos.packages.lib) getExe recursiveUpdate;
  inherit (cymenixos)
    contribution
    filling
    type
    ;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  quickshell =
    cymenixos.tree.nodes."flavors/session/desktop/panel".adapters.quickshell;
  chord = modifiers: key: { inherit modifiers key; };
  super_chord = chord [ "SUPER" ];
  night_light_chord = chord [
    "SUPER"
    "ALT"
  ];
  declared_settings = {
    chords = {
      launcher = super_chord "D";
      power_menu = super_chord "BACKSPACE";
      notification_center = super_chord "N";
      emoji_picker = super_chord "SEMICOLON";
    };
    night_light = {
      chords = {
        brightness = {
          increase = night_light_chord "UP";
          decrease = night_light_chord "DOWN";
        };
        temperature = {
          decrease = night_light_chord "LEFT";
          increase = night_light_chord "RIGHT";
        };
        warmth = night_light_chord "N";
        display = night_light_chord "D";
        reset = night_light_chord "BACKSPACE";
      };
      temperature = {
        minimum = 2500;
        maximum = 6500;
        warmth = 3400;
        step = 250;
      };
      brightness.step = 5;
    };
    power_menu.lock.delay.milliseconds = 1000;
    battery = {
      device = "BAT0";
      levels = {
        warning = 30;
        danger = 15;
      };
    };
    temperature.danger = 80;
    power_supply.sensor = "corsairpsu";
    clock = {
      time = "HH:mm";
      date = "dddd, dd MMMM yyyy";
    };
    mail.client = "thunderbird";
    audio.mixer = "pavucontrol";
    taskbar.exclusions = [ "explorer.exe" ];
  };
  panel = adapter_settings: port_settings: {
    adapter = "hyprland";
    panel = {
      adapter = [ "quickshell" ];
      adapters.quickshell = adapter_settings;
    }
    // port_settings;
  };
  port_instance =
    adapter_settings: port_settings: extension:
    fixture.instance {
      scope = "session";
      key = "desktop.panel.adapters.quickshell";
      flavor =
        fixture.desktop_flavor (panel adapter_settings port_settings) // extension;
    };
  panel_instance = adapter_settings: port_instance adapter_settings { };
  values =
    adapter_settings: path:
    contribution.values path (panel_instance adapter_settings { }).contributions;
  default_values = values { };
  declared_values =
    path:
    contribution.values path
      (port_instance { } declared_settings { }).contributions;
  instance_source =
    instance:
    let
      files = contribution.values [ "files" ] instance.contributions;
    in
    (head files).source;
  panel_source = extension: instance_source (panel_instance { } extension);
  login_assembly = fixture.machine {
    flavor = fixture.desktop_flavor (panel { } { });
  };
  login_key = "flavors.console.session.login";
  login_actions = login_assembly.outcome.interfaces.${login_key}.actions;
  default_look = fromJSON (readFile ../foreign_code/default_look.json);
  theme_template = readFile ../foreign_code/cymenix/Theme.qml;
  cymenix_measures = [
    "60"
    "12"
    "44"
    "12"
    "8"
    "4"
    "14"
    "300"
    "150"
  ];
  declared_measures = [
    "40"
    "6"
    "30"
    "10"
    "6"
    "2"
    "8"
    "200"
    "100"
  ];
  default_fonts = {
    monospace = default_look.font;
    text = default_look.font;
    symbols.family = "";
  };
  measured_theme_text =
    measures: fonts: palette:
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
      (
        [
          fonts.monospace.family
          (toString fonts.monospace.size)
          fonts.text.family
          (toString fonts.text.size)
          fonts.symbols.family
        ]
        ++ measures
      )
      (cymenixos.appearance.palette_text palette theme_template);
  fonts_theme_text = measured_theme_text cymenix_measures;
  theme_text = fonts_theme_text default_fonts;
  interval = milliseconds: { inherit milliseconds; };
  intervals = {
    mail = interval 5000;
    statistics = {
      kernel = interval 1000;
      discovery = interval 30000;
    };
    battery = interval 10000;
    backlight = interval 2000;
    clock = interval 5000;
    graphics_load = interval 5000;
    keyboard_switch = interval 1000;
    lighting = interval 5000;
    key_lights = interval 5000;
  };
  neutral_notifications = {
    position = {
      horizontal = "right";
      vertical = "top";
    };
    expiry = {
      low = interval 5000;
      normal = interval 10000;
      critical = null;
    };
    popup.width = 500;
    transition = interval 200;
  };
  neutral_settings = {
    chords = {
      power_menu = null;
      night_light.reset = null;
    };
    night_light = {
      temperature = {
        minimum = 1000;
        maximum = 20000;
        warmth = 6000;
        step = 100;
      };
      brightness.step = 1;
    };
    battery = {
      device = null;
      levels = {
        warning = null;
        danger = null;
      };
    };
    temperature = {
      sensor = null;
      danger = null;
    };
    power_supply.sensor = null;
    clock = {
      time = null;
      date = null;
      locale = null;
    };
    mail.client = null;
    audio.mixer = null;
    graphics_load = {
      monitor = null;
      load = null;
    };
    keyboards.profiles = null;
    lighting = null;
    links.program = "${xdg-utils}/bin/xdg-open";
    notifications = neutral_notifications;
    taskbar.exclusions = [ ];
    inherit intervals;
    launcher.icon = "start-here";
    dictation.status = null;
  };
  owner_settings = neutral_settings // {
    chords = {
      power_menu = "SUPER+BACKSPACE";
      night_light.reset = "SUPER+ALT+BACKSPACE";
    };
    night_light = {
      inherit (declared_settings.night_light) temperature brightness;
    };
    temperature = {
      sensor = null;
      danger = 80;
    };
    inherit (declared_settings)
      battery
      power_supply
      taskbar
      ;
    clock = declared_settings.clock // {
      locale = null;
    };
    mail.client = "thunderbird";
    audio.mixer = "pavucontrol";
  };
  settings_text =
    settings:
    replaceStrings [ "@panel@" ] [ (toJSON settings) ] (
      readFile ../foreign_code/cymenix/Settings.qml
    );
  background_color =
    palette: match ".*defaultBg: \"([^\"]*)\".*" (theme_text palette);
  locked_command = action: [
    "sh"
    "-c"
    "${login_actions.lock} && sleep 1.000 && ${action}"
  ];
  unlocked_command = action: [ action ];
  power_commands = lock_command: [
    [ login_actions.lock ]
    [ login_actions.logout ]
    (lock_command login_actions.suspension)
    (lock_command login_actions.hibernation)
    [ login_actions.restart ]
    [ login_actions.shutdown ]
  ];
  power_menu_text =
    lock_command:
    replaceStrings
      [
        "@lock@"
        "@logout@"
        "@suspension@"
        "@hibernation@"
        "@restart@"
        "@shutdown@"
      ]
      (map toJSON (power_commands lock_command))
      (readFile ../foreign_code/cymenix/PowerMenu.qml);
  default_theme = theme_text default_look.palette;
  owner_directory =
    settings_directory default_theme owner_settings
      locked_command;
  panel_directory =
    palette:
    settings_directory (theme_text palette) neutral_settings unlocked_command;
  dictation_extension = {
    applications = {
      files.directories.adapter = "xdg_user_dirs";
      dictation.adapter = "voxtype";
    };
  };
  dictation_status =
    let
      assembly = fixture.machine {
        flavor = fixture.desktop_flavor (panel { } { }) // dictation_extension;
      };
      status_key = "preferences.alice.flavors.console.applications.dictation";
      inherit (assembly.outcome.interfaces.${status_key}) status;
    in
    [ status.program ] ++ map argument_text status.arguments;
  dictation_directory = settings_directory default_theme (
    neutral_settings // { dictation.status = dictation_status; }
  ) unlocked_command;
  declared_configuration = {
    geometry = {
      bar = {
        height = 40;
        margin = 6;
      };
      pill = {
        height = 30;
        radius = 10;
        inner_radius = 6;
        spacing = 2;
        padding = 8;
      };
    };
    animation = {
      fade.milliseconds = 200;
      slide.milliseconds = 100;
    };
    intervals.mail.milliseconds = 60000;
    launcher.icon = "nix-snowflake";
  };
  configuration_directory =
    settings_directory
      (measured_theme_text declared_measures default_fonts default_look.palette)
      (
        neutral_settings
        // {
          intervals = intervals // {
            mail = interval 60000;
          };
          launcher.icon = "nix-snowflake";
        }
      )
      unlocked_command;
  settings_directory =
    theme: settings: lock_command:
    callPackage ../panel_configuration {
      source = ../foreign_code/cymenix;
      theme_file = writeText "Theme.qml" theme;
      power_menu_file = writeText "PowerMenu.qml" (power_menu_text lock_command);
      settings_file = writeText "Settings.qml" (settings_text settings);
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
    (theme_adapter.implementation {
      node.shape.corner_radius = null;
      settings = theme_settings;
    }).interface.palette;
  restart_program = "${storeDir}/[a-z0-9]+-session-restart/bin/session-restart";
  variable_summary = variable: { inherit (variable) name value; };
  port_variables =
    port_settings: extension:
    map variable_summary (
      contribution.values [
        "session"
        "variables"
      ] (port_instance { } port_settings extension).contributions
    );
  session_variables = port_variables { };
  icons_extension.appearance.icons.adapter = "papirus";
  shape_extension.appearance.theme = {
    adapter = "catppuccin";
    shape.corner_radius = 6;
  };
  shape_source =
    port_settings:
    instance_source (port_instance { } port_settings shape_extension);
  shape_measures = radius: [
    "60"
    "12"
    "44"
    radius
    "8"
    "4"
    "14"
    "300"
    "150"
  ];
  shape_theme =
    radius:
    measured_theme_text (shape_measures radius) default_fonts flavor_palette;
  shape_directory =
    radius:
    settings_directory (shape_theme radius) neutral_settings unlocked_command;
  cycle_extension.region = region_extension.region // {
    clock.hour_cycle = "twelve_hour_cycle";
  };
  cycle_source =
    port_settings:
    instance_source (port_instance { } port_settings cycle_extension);
  cycle_clock = time: {
    clock = neutral_settings.clock // {
      inherit time;
      locale = "de_DE.UTF-8";
    };
  };
  lighting_extension.hardware.peripherals.lighting.adapter = [ "openrgb" ];
  lighting_assembly = fixture.machine {
    flavor = fixture.desktop_flavor (panel { } { }) // lighting_extension;
  };
  lighting_key = "flavors.console.hardware.peripherals.lighting.adapters.openrgb";
  lighting_commands =
    lighting_assembly.outcome.interfaces.${lighting_key}.commands;
  lighting_directory = callPackage ../panel_configuration {
    source = ../foreign_code/cymenix;
    theme_file = writeText "Theme.qml" default_theme;
    power_menu_file = writeText "PowerMenu.qml" (power_menu_text unlocked_command);
    settings_file = writeText "Settings.qml" (
      settings_text (neutral_settings // { lighting = lighting_commands; })
    );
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
          "true"
          "false"
        ]
        (readFile ../foreign_code/cymenix/Widgets.qml)
    );
  };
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
  declared_bindings = declared_values [ "key_bindings" ];
  reset_command = (head (filter reset_presence declared_bindings)).command;
  repetition_presence = binding: binding.repetition == "repeated_activation";
  repeated_bindings = filter repetition_presence declared_bindings;
  settings_errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = quickshell.settings;
        inherit value;
      }
    );
  port_errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = cymenixos.tree.ports.flavors.session.desktop.panel.settings;
        inherit value;
      }
    );
  filled_settings = filling {
    type = quickshell.settings;
    value = { };
  };
  theme_extension.appearance.theme.adapter = "catppuccin";
  theme_source =
    port_settings:
    instance_source (port_instance { } port_settings theme_extension);
  fonts_extension.appearance.fonts = {
    text.adapter = "iosevka_nerd_font";
    symbols.adapter = "noto_color_emoji";
  };
  fonts_source =
    port_settings:
    instance_source (port_instance { } port_settings fonts_extension);
  font_directory =
    fonts:
    settings_directory (fonts_theme_text fonts default_look.palette)
      neutral_settings
      unlocked_command;
  appearance_fonts = default_fonts // {
    text = {
      family = "Iosevka Nerd Font";
      size = 12;
    };
    symbols.family = "Noto Color Emoji";
  };
  neutral_directory =
    settings:
    settings_directory default_theme (
      neutral_settings // settings
    ) unlocked_command;
  cursor_presence = text: match "XCURSOR_.*" text != null;
  cursor_arguments =
    port_settings: extension:
    let
      services = contribution.values [
        "session"
        "services"
        "graphical_session"
      ] (port_instance { } port_settings extension).contributions;
      arguments = map argument_text (head services).invocation.arguments;
    in
    filter cursor_presence arguments;
  cursor_extension.appearance.cursor.adapter = "bibata";
  region_extension.region = {
    adapter = "glibc";
    language = "de_DE.UTF-8";
  };
  region_source =
    port_settings:
    instance_source (port_instance { } port_settings region_extension);
  region_clock = locale: {
    clock = neutral_settings.clock // {
      inherit locale;
    };
  };
  mail_extension.applications = {
    files.directories.adapter = "xdg_user_dirs";
    mail.accounts = {
      default_account = "private";
      private = {
        address = "alice@example.com";
        display_name = "Alice";
        login = {
          name = "alice";
          password_file = "/run/secrets/mail";
        };
        servers = {
          submission.host = "smtp.example.com";
          retrieval.host = "imap.example.com";
        };
      };
    };
    mail.clients = {
      adapter = [ "thunderbird" ];
      adapters.thunderbird.profile_name = "alice";
    };
  };
  mail_source =
    port_settings: instance_source (port_instance { } port_settings mail_extension);
  mixer_source =
    port_settings:
    instance_source (
      fixture.instance {
        scope = "session";
        key = "desktop.panel.adapters.quickshell";
        flavor = recursiveUpdate (fixture.desktop_flavor (panel { } port_settings)) {
          session.audio.mixer = pavucontrol;
        };
      }
    );
  keyboards_extension.hardware.peripherals.input.keyboards.adapter = [
    "wooting"
  ];
  keyboards_assembly = fixture.machine {
    flavor = fixture.desktop_flavor (panel { } { }) // keyboards_extension;
  };
  keyboards_key = "flavors.console.hardware.peripherals.input.keyboards.adapters.wooting";
  keyboard_profiles =
    keyboards_assembly.outcome.interfaces.${keyboards_key}.commands.profiles;
  switch_widgets_file = writeText "Widgets.qml" (
    replaceStrings
      [
        "@graphics_load@"
        "@keyboard_switch@"
        "@lighting@"
        "@key_lights@"
      ]
      [
        "false"
        "true"
        "false"
        "false"
      ]
      (readFile ../foreign_code/cymenix/Widgets.qml)
  );
  keyboards_directory = callPackage ../panel_configuration {
    source = ../foreign_code/cymenix;
    theme_file = writeText "Theme.qml" default_theme;
    power_menu_file = writeText "PowerMenu.qml" (power_menu_text unlocked_command);
    settings_file = writeText "Settings.qml" (
      settings_text (neutral_settings // { keyboards.profiles = keyboard_profiles; })
    );
    widgets_file = switch_widgets_file;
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
    name = "quickshell binds no key where the person declares no chord";
    outcome = default_values [ "key_bindings" ];
    expectation = [ ];
  }
  {
    name = "quickshell binds the declared chords of its parts and of its night light";
    outcome = map binding_key declared_bindings;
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
    name = "the settings of the panel are neutral where the person declares none";
    outcome = panel_source { };
    expectation = "${panel_directory default_look.palette}";
  }
  {
    name = "the declared settings of the panel reach its settings and its power menu";
    outcome = instance_source (port_instance { } declared_settings { });
    expectation = "${owner_directory}";
  }
  {
    name = "the declared geometry, animation, intervals and icon reach the configuration";
    outcome = instance_source (
      panel_instance { configuration = declared_configuration; } { }
    );
    expectation = "${configuration_directory}";
  }
  {
    name = "the pill of the dictation follows a dictation of the flavor";
    outcome = panel_source {
      applications = {
        files.directories.adapter = "xdg_user_dirs";
        dictation.adapter = "voxtype";
      };
    };
    expectation = "${dictation_directory}";
  }
  {
    name = "a chord of the panel is a desktop chord, never a text";
    outcome = port_errors { chords.launcher = "SUPER+D"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the lock of the power menu waits for a duration, never a bare number";
    outcome = port_errors { power_menu.lock.delay = 1000; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the launcher of quickshell shows the icon start-here by default";
    outcome = filled_settings.configuration.launcher.icon;
    expectation = "start-here";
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
      background = [ "#202020" ];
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
    outcome = (panel_instance { } { }).interface.notifications != null;
    expectation = true;
  }
  {
    name = "a panel that serves the notifications sends them through notify-send";
    outcome = baseNameOf (panel_instance { } { }).interface.notifications.sender;
    expectation = "notify-send";
  }
  {
    name = "the configuration cymenix hosts the tray";
    outcome = (panel_instance { } { }).interface.tray;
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
    name = "a configuration that serves no notifications states no notification service";
    outcome =
      (panel_instance {
        configuration.notification_service = "absence";
      } { }).interface.notifications;
    expectation = null;
  }
  {
    name = "the exception of the panel lays its border over the border of the theme";
    outcome = theme_source { appearance.theme.palette.border = "#123456"; };
    expectation = "${panel_directory (flavor_palette // { border = "#123456"; })}";
  }
  {
    name = "a panel that declines the theme keeps its default look";
    outcome = theme_source { appearance.theme.presence = "absence"; };
    expectation = "${panel_directory default_look.palette}";
  }
  {
    name = "the text and the symbols fonts of the appearance reach the theme of the panel";
    outcome = fonts_source { };
    expectation = "${font_directory appearance_fonts}";
  }
  {
    name = "the exception of the panel lays its text font over the text font";
    outcome = fonts_source {
      appearance.fonts.text = {
        family = "Iosevka Nerd Font Mono";
        size = 16;
      };
    };
    expectation = "${font_directory (
      appearance_fonts
      // {
        text = {
          family = "Iosevka Nerd Font Mono";
          size = 16;
        };
      }
    )}";
  }
  {
    name = "a panel that declines the symbols font draws its emoji in the default family";
    outcome = fonts_source { appearance.fonts.symbols.presence = "absence"; };
    expectation = "${font_directory (
      appearance_fonts // { symbols.family = ""; }
    )}";
  }
  {
    name = "quickshell starts with the cursor of the appearance";
    outcome = cursor_arguments { } cursor_extension;
    expectation = [
      "XCURSOR_THEME=Bibata-Modern-Classic"
      "XCURSOR_SIZE=16"
    ];
  }
  {
    name = "the exception of the panel lays its size over the cursor";
    outcome = cursor_arguments { appearance.cursor.size = 32; } cursor_extension;
    expectation = [
      "XCURSOR_THEME=Bibata-Modern-Classic"
      "XCURSOR_SIZE=32"
    ];
  }
  {
    name = "quickshell names no cursor where the person has none";
    outcome = cursor_arguments { } { };
    expectation = [ ];
  }
  {
    name = "a panel that declines the cursor starts without the cursor of the appearance";
    outcome = cursor_arguments {
      appearance.cursor.presence = "absence";
    } cursor_extension;
    expectation = [ ];
  }
  {
    name = "a panel that declines the icons names no theme of icons";
    outcome = port_variables {
      appearance.icons.presence = "absence";
    } icons_extension;
    expectation = [ ];
  }
  {
    name = "the pills of the panel take the corner radius of the theme";
    outcome = shape_source { };
    expectation = "${shape_directory "6"}";
  }
  {
    name = "the exception of the panel lays its corner radius over the theme";
    outcome = shape_source { appearance.theme.shape.corner_radius = 4; };
    expectation = "${shape_directory "4"}";
  }
  {
    name = "a declared radius of the pills wins over the corner radius of the theme";
    outcome = instance_source (
      port_instance {
        configuration.geometry.pill.radius = 9;
      } { } shape_extension
    );
    expectation = "${shape_directory "9"}";
  }
  {
    name = "the clock of the panel follows the hour cycle of the region";
    outcome = cycle_source { };
    expectation = "${neutral_directory (cycle_clock "h:mm AP")}";
  }
  {
    name = "a declared time format of the clock wins over the hour cycle of the region";
    outcome = cycle_source { clock.time = "HH:mm"; };
    expectation = "${neutral_directory (cycle_clock "HH:mm")}";
  }
  {
    name = "the clock of the panel follows the time format of the region";
    outcome = region_source { };
    expectation = "${neutral_directory (region_clock "de_DE.UTF-8")}";
  }
  {
    name = "the exception of the panel lays its time format over the region";
    outcome = region_source { region.formats.time = "en_GB.UTF-8"; };
    expectation = "${neutral_directory (region_clock "en_GB.UTF-8")}";
  }
  {
    name = "a panel that declines the region keeps the locale of its process";
    outcome = region_source { region.presence = "absence"; };
    expectation = "${panel_directory default_look.palette}";
  }
  {
    name = "a click on the mail starts the default mail client";
    outcome = mail_source { };
    expectation = "${neutral_directory { mail.client = "thunderbird"; }}";
  }
  {
    name = "a declared mail client wins over the default mail client";
    outcome = mail_source { mail.client = "neomutt"; };
    expectation = "${neutral_directory { mail.client = "neomutt"; }}";
  }
  {
    name = "a click on the sound starts the mixer of the sound server";
    outcome = mixer_source { };
    expectation = "${neutral_directory { audio.mixer = getExe pavucontrol; }}";
  }
  {
    name = "a declared mixer wins over the mixer of the sound server";
    outcome = mixer_source { audio.mixer = "pwvucontrol"; };
    expectation = "${neutral_directory { audio.mixer = "pwvucontrol"; }}";
  }
  {
    name = "the declared notifications reach the settings of the panel";
    outcome = instance_source (
      port_instance { } {
        notifications = {
          position.horizontal = "left";
          popup.width = 400;
          expiry.normal.milliseconds = 5000;
        };
      } { }
    );
    expectation = "${neutral_directory {
      notifications = neutral_notifications // {
        position = neutral_notifications.position // {
          horizontal = "left";
        };
        popup.width = 400;
        expiry = neutral_notifications.expiry // {
          normal = interval 5000;
        };
      };
    }}";
  }
  {
    name = "the switch of the keyboard runs the profile commands of the keyboard";
    outcome = instance_source (
      port_instance {
        configuration.widgets.keyboard_switch = true;
      } { } keyboards_extension
    );
    expectation = "${keyboards_directory}";
  }
  {
    name = "a widget stays off where no adapter states its commands";
    outcome = instance_source (
      panel_instance {
        configuration.widgets = {
          graphics_load = true;
          keyboard_switch = true;
          lighting = true;
        };
      } { }
    );
    expectation = "${panel_directory default_look.palette}";
  }
  {
    name = "the lighting of the panel runs the commands of the lighting";
    outcome = instance_source (
      port_instance {
        configuration.widgets.lighting = true;
      } { } lighting_extension
    );
    expectation = "${lighting_directory}";
  }
]
