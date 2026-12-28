{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    dirOf
    head
    match
    readFile
    replaceStrings
    toJSON
    ;
  inherit (cymenixos)
    packages
    ;
  inherit (cymenixos.appearance) palette_text;
  inherit (packages) writeText;
  offered_values =
    stated_instance:
    let
      inherit (stated_instance) realization;
      channel_values =
        channel: structure:
        map (
          value:
          cymenixos.filling {
            type = structure;
            inherit value;
          }
        ) (realization.${channel} or [ ]);
    in
    channel_values "home" cymenixos.linux.structures.channels.home
    ++ channel_values "bus" cymenixos.linux.structures.channels.bus;
  desktop =
    notifications: panels:
    {
      adapter = "hyprland";
      notifications = {
        adapter = "swaync";
      }
      // notifications;
    }
    // panels;
  quickshell_panel = panel_settings: {
    adapter = [ "quickshell" ];
    adapters.quickshell = panel_settings;
  };
  absent_service.configuration.notification_service = false;
  center =
    {
      notifications ? { },
      extension ? { },
      panels ? { },
    }:
    fixture.instance {
      scope = "session";
      key = "desktop.notifications";
      flavor = fixture.desktop_flavor (desktop notifications panels) // extension;
    };
  error_path = stated_error: {
    inherit (stated_error) variant;
    path = concatStringsSep "." stated_error.path;
  };
  plain_center = center { };
  error_variant = stated_error: stated_error.variant;
  expiry_errors =
    expiry:
    map error_variant (center { notifications = { inherit expiry; }; }).errors;
  values = path: cymenixos.linux.field_values path (offered_values plain_center);
  entry_path = entry: entry.path;
  inherit (fixture) program_name;
  file_source =
    path: arguments: fixture.file_source path (offered_values (center arguments));
  configuration_source = file_source ".config/swaync/config.json";
  style_source = file_source ".config/swaync/style.css";
  style_template = readFile ../foreign_code/style.css;
  palette_template = readFile ../foreign_code/palette.css;
  default_colors = readFile ../foreign_code/colors.css;
  color_definition =
    name: colors: match ".*@define-color ${name} ([^;]*);.*" colors;
  default_radii = [
    "5"
    "7"
    "10"
  ];
  style_file_with =
    {
      transition ? "200",
      radii ? default_radii,
    }:
    colors: font: font_size:
    let
      placeholders = [
        "@colors@"
        "@font@"
        "@font_size@"
        "@transition@"
        "@radius@"
        "@default_action_radius@"
        "@action_radius@"
      ];
      replacements = [
        colors
        font
        font_size
        transition
      ]
      ++ radii;
      style_text = replaceStrings placeholders replacements style_template;
    in
    "${writeText "style.css" style_text}";
  style_file = style_file_with { };
  rounded_theme =
    radius:
    theme
    // {
      appearance.theme = theme.appearance.theme // {
        shape.corner_radius = radius;
      };
    };
  theme_radius_style = style_file_with {
    radii = [
      "3"
      "3"
      "3"
    ];
  } theme_colors "sans-serif" "";
  radius_exception.appearance.theme.shape.corner_radius = 3;
  theme_declination.appearance.theme = null;
  theme_machine = fixture.machine { flavor = theme; };
  theme_path = "preferences.alice.flavors.console.appearance.theme";
  theme_palette = theme_machine.outcome.interfaces.${theme_path}.palette;
  theme_colors = palette_text theme_palette palette_template;
  theme_style = style_file theme_colors "sans-serif" "";
  default_style = style_file default_colors "sans-serif" "";
  text_size = "    font-size: 12pt;";
  text_font_style = style_file default_colors "Iosevka Nerd Font" text_size;
  color_pattern = ".*(#[0-9a-fA-F]{3}|rgba?[(]).*";
  theme.appearance.theme.adapter = "catppuccin";
  text_font.appearance.fonts.text.adapter = "iosevka_nerd_font";
  family_exception.appearance.fonts.text.family = "Lilex Nerd Font";
  default_configuration = {
    "cssPriority" = "user";
    "positionX" = "right";
    "positionY" = "top";
    "control-center-margin-top" = 0;
    "control-center-margin-bottom" = 0;
    "control-center-margin-right" = 0;
    "control-center-margin-left" = 0;
    "notification-body-image-height" = 100;
    "notification-body-image-width" = 200;
    "timeout" = 10;
    "timeout-low" = 5;
    "timeout-critical" = 0;
    "control-center-width" = 500;
    "control-center-height" = 600;
    "notification-window-width" = 500;
    "transition-time" = 200;
    widgets = [
      "inhibitors"
      "title"
      "dnd"
      "notifications"
    ];
  };
  configuration_file =
    configuration: "${writeText "config.json" (toJSON configuration)}";
  declared_notifications = {
    position = {
      horizontal_alignment = "left";
      vertical_alignment = "bottom";
    };
    expiry = {
      normal_urgency.milliseconds = 8000;
      critical_urgency.milliseconds = 30000;
    };
    popup.width = 400;
    transition.milliseconds = 100;
    adapters.swaync = {
      center = {
        size.height = 900;
        margin.top_edge = 10;
        widgets = [
          "title"
          "mpris"
        ];
      };
      images.body.width = 300;
    };
  };
  declared_configuration = default_configuration // {
    "positionX" = "left";
    "positionY" = "bottom";
    "timeout" = 8;
    "timeout-critical" = 30;
    "notification-window-width" = 400;
    "transition-time" = 100;
    "control-center-height" = 900;
    "control-center-margin-top" = 10;
    "notification-body-image-width" = 300;
    widgets = [
      "title"
      "mpris"
    ];
  };
in
[
  {
    name = "swaync writes its configuration and its style in the home";
    outcome = map entry_path (values [ "files" ]);
    expectation = [
      ".config/swaync/config.json"
      ".config/swaync/style.css"
    ];
  }
  {
    name = "swaync hands its services to the session bus, which starts swaync for each name";
    outcome =
      let
        work = cymenixos.filling {
          type = cymenixos.linux.structures.channels.bus;
          value = head plain_center.realization.bus;
        };
        service_value = service: {
          inherit (service) name;
          program = service.invocation.program;
        };
      in
      map service_value work.session.services;
    expectation = [
      {
        name = "org.freedesktop.Notifications";
        program = "${packages.swaynotificationcenter}/bin/swaync";
      }
      {
        name = "org.erikreider.swaync.cc";
        program = "${packages.swaynotificationcenter}/bin/swaync";
      }
    ];
  }
  {
    name = "swaync installs its program";
    outcome = map program_name (values [ "programs" ]);
    expectation = [ "SwayNotificationCenter" ];
  }
  {
    name = "the configuration of swaync retains the defaults of swaync, whatever the theme";
    outcome = map configuration_source [
      { }
      { extension = theme; }
    ];
    expectation = [
      (configuration_file default_configuration)
      (configuration_file default_configuration)
    ];
  }
  {
    name = "the declared settings of the notifications and of swaync reach its configuration";
    outcome = configuration_source { notifications = declared_notifications; };
    expectation = configuration_file declared_configuration;
  }
  {
    name = "an expiry of swaync that is no whole second, or under one, is an error for every user";
    outcome = map expiry_errors [
      { normal_urgency.milliseconds = 1500; }
      { low_urgency.milliseconds = 500; }
      { critical_urgency.milliseconds = 30000; }
    ];
    expectation = [
      [
        "type_mismatch"
        "type_mismatch"
      ]
      [
        "type_mismatch"
        "type_mismatch"
      ]
      [ ]
    ];
  }
  {
    name = "the palette of the theme is the background of the center of swaync";
    outcome = {
      style = style_source { extension = theme; };
      background = color_definition "cc-bg" palette_template;
    };
    expectation = {
      style = theme_style;
      background = [ "@background@" ];
    };
  }
  {
    name = "the palette of the theme colors the frame and the close button of swaync";
    outcome = {
      style = style_source { extension = theme; };
      frame = color_definition "frame-color" palette_template;
      close = color_definition "close-color" palette_template;
    };
    expectation = {
      style = theme_style;
      frame = [ "@border@" ];
      close = [ "@error@" ];
    };
  }
  {
    name = "swaync without a theme takes the colors of its foreign defaults";
    outcome = {
      style = style_source { };
      frame = color_definition "frame-color" default_colors;
      close = color_definition "close-color" default_colors;
    };
    expectation = {
      style = default_style;
      frame = [ "rgba(255, 255, 255, 0.15)" ];
      close = [ "rgb(78, 78, 78)" ];
    };
  }
  {
    name = "swaync without a theme borrows no color of a foreign theme";
    outcome = map (color: match ".*${color}.*" default_colors) [
      "#7aa2f7"
      "#f7768e"
      "#34548a"
      "rgba[(]26, 27, 38"
    ];
    expectation = [
      null
      null
      null
      null
    ];
  }
  {
    name = "the corner radius of the theme rounds every surface of swaync";
    outcome = style_source { extension = rounded_theme 3; };
    expectation = theme_radius_style;
  }
  {
    name = "an exception of the corner radius at the node wins over the theme";
    outcome = style_source {
      notifications = radius_exception;
      extension = theme;
    };
    expectation = theme_radius_style;
  }
  {
    name = "swaync retains its own radii and colors where its exception declines the theme";
    outcome = style_source {
      notifications = theme_declination;
      extension = rounded_theme 3;
    };
    expectation = default_style;
  }
  {
    name = "the transition of the notifications reaches the style of swaync";
    outcome = style_source { notifications.transition.milliseconds = 100; };
    expectation = style_file_with {
      transition = "100";
    } default_colors "sans-serif" "";
  }
  {
    name = "the style of swaync names no color of its own beside the palette";
    outcome = match color_pattern style_template;
    expectation = null;
  }
  {
    name = "the size of the font of text is the size of swaync, none of its own without one";
    outcome = {
      default_size = style_source { };
      text_size = style_source { extension = text_font; };
    };
    expectation = {
      default_size = default_style;
      text_size = text_font_style;
    };
  }
  {
    name = "the family of the font of text is the font of swaync, sans serif without one";
    outcome = {
      default_font = style_source { };
      text_font = style_source { extension = text_font; };
    };
    expectation = {
      default_font = default_style;
      text_font = text_font_style;
    };
  }
  {
    name = "an exception of the family of the font wins over the font of text";
    outcome = style_source {
      notifications = family_exception;
      extension = text_font;
    };
    expectation = style_file default_colors "Lilex Nerd Font" text_size;
  }
  {
    name = "a panel that serves the notifications beside swaync is a collision of every user";
    outcome =
      map error_path
        (center {
          panels.panel = quickshell_panel { };
        }).errors;
    expectation = [
      {
        variant = "notification_service_collision";
        path =
          "preferences.alice.flavors.console.session.desktop.panel.adapters.quickshell"
          + ".configuration.notification_service";
      }
      {
        variant = "notification_service_collision";
        path =
          "preferences.bob.flavors.console.session.desktop.panel.adapters.quickshell"
          + ".configuration.notification_service";
      }
    ];
  }
  {
    name = "swaync beside a panel that serves no notifications serves them alone";
    outcome =
      (center {
        panels.panel = quickshell_panel absent_service;
      }).errors;
    expectation = [ ];
  }
  {
    name = "swaync without a panel serves the notifications alone";
    outcome = plain_center.errors;
    expectation = [ ];
  }
  {
    name = "swaync offers notify-send as the sender of a notification";
    outcome = baseNameOf plain_center.interface.sender;
    expectation = "notify-send";
  }
  {
    name = "swaync offers the check of a machine the probes of the notifications it serves";
    outcome = map (stated_probe: stated_probe.expectation) (values [ "probes" ]);
    expectation = [
      "notification sent by alice"
      "notifications served by swaync of alice only"
    ];
  }
  {
    name = "the probe of the notifications finds swaync by its program and by its wrapper";
    outcome =
      let
        program = packages.lib.getExe packages.swaynotificationcenter;
        wrapped_program = "${dirOf program}/.${baseNameOf program}-wrapped";
      in
      map (command: match ".*swaync.*" command != null) [
        program
        wrapped_program
      ];
    expectation = [
      true
      true
    ];
  }
]
