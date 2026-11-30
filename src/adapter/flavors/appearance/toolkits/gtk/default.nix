{
  core,
  ports,
  packages,
  account_home,
  ...
}:
let
  inherit (builtins)
    concatStringsSep
    filter
    readFile
    replaceStrings
    ;
  inherit (packages)
    dbus
    dconf
    hicolor-icon-theme
    lib
    makeDesktopItem
    writeText
    zenity
    ;
  inherit (lib)
    mapNullable
    nameValuePair
    optional
    optionals
    ;
  inherit (core.module_system) adapter contribution;
  inherit (core.concern) binding;
  inherit (core) process;
  inherit (ports) preferences;
  font_text = font: "${font.family} ${toString font.size}";
  value_presence = entry: entry.value != null;
  stated_entries = named_values: filter value_presence named_values;
  second_version_line =
    entry:
    if entry.name == "gtk-cursor-theme-size" then
      "${entry.name} = ${entry.value}"
    else
      "${entry.name} = \"${entry.value}\"";
  settings_line = entry: "${entry.name}=${entry.value}";
  line_text = lines: concatStringsSep "\n" lines + "\n";
  desktop_entry = makeDesktopItem {
    name = "zenity";
    desktopName = "Zenity";
    genericName = "Dialog window";
    icon = "zenity";
    exec = "${zenity}/bin/zenity";
    terminal = false;
  };
  interface_step =
    key: value:
    let
      arguments = [
        "--"
        "${dconf}/bin/dconf"
        "write"
        "/org/gnome/desktop/interface/${key}"
        value
      ];
      invocation = process.invocation "${dbus}/bin/dbus-run-session" arguments;
      environment.XDG_DATA_DIRS = "${dconf}/share";
      step_name = "gtk_${replaceStrings [ "-" ] [ "_" ] key}";
    in
    process.step step_name (invocation // { inherit environment; }) { };
  text_step = entry: interface_step entry.name "'${entry.value}'";
  integer_step = entry: interface_step entry.name entry.value;
  settings_entry = directory: source: {
    path = ".config/${directory}/settings.ini";
    source = "${source}";
  };
  style_template = readFile ./foreign_code/gtk.css;
  style_entry = directory: style: {
    path = ".config/${directory}/gtk.css";
    source = "${style}";
  };
  backends = {
    wayland = "wayland,x11,*";
    x11 = "x11";
  };
in
adapter {
  port = ports.flavors.appearance.toolkits;
  name = "gtk";
  receivers = [ preferences ];
  implementation =
    {
      node,
      dependencies,
      entries,
      ...
    }:
    let
      inherit (dependencies) desktop;
      exceptions = node.appearance;
      theme = binding {
        interface = dependencies.theme;
        exception = exceptions.theme;
      };
      theme_errors = core.concern.errors {
        interface = dependencies.theme;
        exception = exceptions.theme;
        path = [
          "appearance"
          "theme"
        ];
        key = ports.flavors.appearance.theme.key;
      };
      cursor = binding {
        interface = dependencies.cursor;
        exception = exceptions.cursor;
      };
      cursor_errors = core.concern.errors {
        interface = dependencies.cursor;
        exception = exceptions.cursor;
        path = [
          "appearance"
          "cursor"
        ];
        key = ports.flavors.appearance.cursor.key;
      };
      font = binding {
        interface = dependencies.font;
        exception = exceptions.fonts.text;
      };
      font_errors = core.concern.errors {
        interface = dependencies.font;
        exception = exceptions.fonts.text;
        path = [
          "appearance"
          "fonts"
          "text"
        ];
        key = ports.flavors.appearance.fonts.text.key;
      };
      theme_presence = theme != null;
      theme_mode = if theme_presence then theme.mode else "dark_mode";
      dark_preference = if theme_mode == "dark_mode" then "1" else "0";
      dark_line = "gtk-application-prefer-dark-theme=${dark_preference}";
      font_name = mapNullable font_text font;
      cursor_name = if cursor == null then null else cursor.name;
      cursor_size = if cursor == null then null else toString cursor.size;
      settings_entries = stated_entries [
        (nameValuePair "gtk-cursor-theme-name" cursor_name)
        (nameValuePair "gtk-cursor-theme-size" cursor_size)
        (nameValuePair "gtk-font-name" font_name)
      ];
      second_version_lines = map second_version_line settings_entries ++ [
        dark_line
      ];
      second_version_settings = writeText "gtkrc-2.0" (
        line_text second_version_lines
      );
      settings_lines = [
        "[Settings]"
        dark_line
      ]
      ++ map settings_line settings_entries;
      settings_file = writeText "settings.ini" (line_text settings_lines);
      style = writeText "gtk.css" (
        core.appearance.palette_text theme.palette style_template
      );
      style_files = optionals theme_presence [
        (style_entry "gtk-3.0" style)
        (style_entry "gtk-4.0" style)
      ];
      color_scheme = if theme_mode == "dark_mode" then "prefer-dark" else "default";
      interface_entries = stated_entries [
        (nameValuePair "font-name" font_name)
        (nameValuePair "cursor-theme" cursor_name)
        (nameValuePair "color-scheme" color_scheme)
      ];
      size_entries = stated_entries [
        (nameValuePair "cursor-size" cursor_size)
      ];
      steps = map text_step interface_entries ++ map integer_step size_entries;
      user_home = account_home entries.user;
      second_version_path = "${user_home}/.config/gtk-2.0/settings.ini";
      backend_variables = optional (desktop != null) (
        nameValuePair "GDK_BACKEND" backends.${desktop.display_protocol}
      );
      variables = [
        (nameValuePair "GTK2_RC_FILES" second_version_path)
      ]
      ++ backend_variables;
    in
    {
      errors = theme_errors ++ cursor_errors ++ font_errors;
      contributions = [
        (contribution preferences {
          programs = [
            hicolor-icon-theme
            dconf
            desktop_entry
          ];
          files = [
            (settings_entry "gtk-2.0" second_version_settings)
            (settings_entry "gtk-3.0" settings_file)
            (settings_entry "gtk-4.0" settings_file)
          ]
          ++ style_files;
          session = { inherit variables; };
          activation = { inherit steps; };
        })
      ];
    };
}
