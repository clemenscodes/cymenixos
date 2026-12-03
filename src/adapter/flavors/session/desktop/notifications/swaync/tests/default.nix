{ cymenixos, platform, ... }:
let
  inherit (builtins) concatStringsSep match readFile;
  inherit (cymenixos)
    contribution
    ;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  desktop =
    notifications: panel:
    {
      adapter = "hyprland";
      notifications = {
        adapter = "swaync";
      }
      // notifications;
    }
    // panel;
  quickshell_panel = panel_settings: {
    panel = {
      adapter = "quickshell";
      adapters.quickshell = panel_settings;
    };
  };
  center =
    {
      notifications ? { },
      extension ? { },
      panel ? { },
    }:
    fixture.instance {
      scope = "session";
      key = "desktop.notifications";
      flavor = fixture.desktop_flavor (desktop notifications panel) // extension;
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
  style_value =
    pattern: arguments:
    match ".*${pattern}.*" (
      readFile (file_source ".config/swaync/style.css" arguments)
    );
  background = style_value "@define-color cc-bg ([^;]*);";
  frame = style_value "@define-color frame-color ([^;]*);";
  close = style_value "@define-color close-color ([^;]*);";
  font_size = style_value "\n    font-size: ([0-9]+pt);\n";
  style_template = readFile ../foreign_code/style.css;
  color_pattern = ".*(#[0-9a-fA-F]{3}|rgba?[(]).*";
  font_family = style_value "font-family: \"([^\"]*)\";";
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
    outcome = background { extension = theme; };
    expectation = [ "#24273a" ];
  }
  {
    name = "the palette of the theme colors the frame and the close button of swaync";
    outcome = {
      frame = frame { extension = theme; };
      close = close { extension = theme; };
    };
    expectation = {
      frame = [ "#494d64" ];
      close = [ "#ed8796" ];
    };
  }
  {
    name = "swaync without a theme takes the colors of its foreign defaults";
    outcome = {
      frame = frame { };
      close = close { };
    };
    expectation = {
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
      default_size = font_size { };
      text_size = font_size { extension = text_font; };
    };
    expectation = {
      default_size = null;
      text_size = [ "12pt" ];
    };
  }
  {
    name = "the family of the font of text is the font of swaync, sans serif without one";
    outcome = {
      default_font = font_family { };
      text_font = font_family { extension = text_font; };
    };
    expectation = {
      default_font = [ "sans-serif" ];
      text_font = [ "Iosevka Nerd Font" ];
    };
  }
  {
    name = "an exception of the family of the font wins over the font of text";
    outcome = font_family {
      notifications = family_exception;
      extension = text_font;
    };
    expectation = [ "Lilex Nerd Font" ];
  }
  {
    name = "swaync beside a panel that serves the notifications is a collision of every user";
    outcome = map error_path (center { panel = quickshell_panel { }; }).errors;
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
        panel = quickshell_panel { configuration.notification_service = "absence"; };
      }).errors;
    expectation = [ ];
  }
  {
    name = "swaync without a panel serves the notifications alone";
    outcome = plain_center.errors;
    expectation = [ ];
  }
]
