{ core, platform }:
let
  inherit (builtins) match readFile;
  inherit (core.module_system) contribution;
  fixture = import ../../../../../tests/fixture { inherit core platform; };
  desktop = notifications: {
    adapter = "hyprland";
    notifications = {
      adapter = "swaync";
    }
    // notifications;
  };
  center =
    {
      notifications ? { },
      extension ? { },
    }:
    fixture.instance {
      scope = "session";
      key = "desktop.notifications";
      flavor = fixture.desktop_flavor (desktop notifications) // extension;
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
  font_family = style_value "font-family: \"([^\"]*)\";";
  theme.appearance.theme.adapter = "catppuccin";
  text_font.appearance.fonts.text.adapter = "iosevka_nerd_font";
  family_exception.appearance.fonts.text.family = "Lilex Nerd Font";
in
[
  {
    name = "swaync places its configuration and its style in the home";
    outcome = map entry_path (values [ "files" ]);
    expectation = [
      ".config/swaync/config.json"
      ".config/swaync/style.css"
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
]
