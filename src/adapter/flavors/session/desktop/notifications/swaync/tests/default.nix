{ cymenixos, platform, ... }:
let
  inherit (builtins)
    concatStringsSep
    match
    readFile
    replaceStrings
    ;
  inherit (cymenixos)
    contribution
    packages
    ;
  inherit (cymenixos.appearance) palette_text;
  inherit (packages) writeText;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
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
  absent_service.configuration.notification_service = "absence";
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
  values = path: contribution.values path plain_center.contributions;
  entry_path = entry: entry.path;
  inherit (fixture) program_name;
  file_source =
    path: arguments: fixture.file_source path (center arguments).contributions;
  configuration_source = file_source ".config/swaync/config.json";
  style_source = file_source ".config/swaync/style.css";
  style_template = readFile ../foreign_code/style.css;
  palette_template = readFile ../foreign_code/palette.css;
  default_colors = readFile ../foreign_code/colors.css;
  color_definition =
    name: colors: match ".*@define-color ${name} ([^;]*);.*" colors;
  style_file =
    colors: font: font_size:
    let
      placeholders = [
        "@colors@"
        "@font@"
        "@font_size@"
      ];
      replacements = [
        colors
        font
        font_size
      ];
      style_text = replaceStrings placeholders replacements style_template;
    in
    "${writeText "style.css" style_text}";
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
in
[
  {
    name = "swaync places its configuration, its style and its services of the bus in the home";
    outcome = map entry_path (values [ "files" ]);
    expectation = [
      ".config/swaync/config.json"
      ".config/swaync/style.css"
      ".local/share/dbus-1/services/org.erikreider.swaync.service"
      ".local/share/dbus-1/services/org.erikreider.swaync.cc.service"
    ];
  }
  {
    name = "swaync installs its program";
    outcome = map program_name (values [ "programs" ]);
    expectation = [ "SwayNotificationCenter" ];
  }
  {
    name = "the configuration of swaync is its foreign configuration, whatever the theme";
    outcome = map configuration_source [
      { }
      { extension = theme; }
    ];
    expectation = [
      "${../foreign_code/config.json}"
      "${../foreign_code/config.json}"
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
      frame = [ "#34548a" ];
      close = [ "#f7768e" ];
    };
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
    name = "swaync beside a panel that serves the notifications is a collision of every user";
    outcome =
      map error_path
        (center {
          panels.panel = quickshell_panel { };
        }).errors;
    expectation = [
      {
        variant = "notification_service_collision";
        path = "preferences.alice.flavors.console.session.desktop.notifications.adapter";
      }
      {
        variant = "notification_service_collision";
        path = "preferences.bob.flavors.console.session.desktop.notifications.adapter";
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
]
