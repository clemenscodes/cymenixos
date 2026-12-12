{ cymenixos, ... }:
let
  inherit (builtins)
    concatMap
    concatStringsSep
    elem
    filter
    readFile
    ;
  inherit (cymenixos)
    account_home
    adapter
    concern
    contribution
    ports
    process
    structure
    type
    ;
  inherit (cymenixos.packages)
    dbus
    dconf
    hicolor-icon-theme
    lib
    makeDesktopItem
    writeShellApplication
    writeText
    xdg-desktop-portal-gtk
    zenity
    ;
  inherit (lib)
    mapNullable
    nameValuePair
    optional
    optionals
    ;
  inherit (cymenixos.ports) preferences;
  inherit (structure) field;
  widget_theme_names = structure "gtk widget theme names" {
    dark_mode = field (type.option type.text) { default = null; };
    light_mode = field (type.option type.text) { default = null; };
  };
  widget_theme_structure = structure "gtk widget theme" {
    names = field widget_theme_names { default = { }; };
    packages = structure.list_field type.derivation;
  };
  accent_names = [
    "blue"
    "teal"
    "green"
    "yellow"
    "orange"
    "red"
    "pink"
    "purple"
    "slate"
  ];
  portal_backend = package: {
    inherit package;
    name = "gtk";
  };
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
  interface_writer = writeShellApplication {
    name = "dconf-interface-writer";
    runtimeInputs = [ dconf ];
    text = ''
      while [ "$#" -gt 0 ]; do
        dconf write "/org/gnome/desktop/interface/$1" "$2"
        shift 2
      done
    '';
  };
  activation_bus_daemon = writeShellApplication {
    name = "activation-bus-daemon";
    text = ''
      exec ${dbus}/bin/dbus-daemon --syslog-only "$@"
    '';
  };
  text_arguments = entry: [
    entry.name
    "'${entry.value}'"
  ];
  integer_arguments = entry: [
    entry.name
    entry.value
  ];
  interface_step =
    value_arguments:
    let
      arguments = [
        "--dbus-daemon=${activation_bus_daemon}/bin/activation-bus-daemon"
        "--config-file"
        "${activation_bus}"
        "--"
        "${interface_writer}/bin/dconf-interface-writer"
      ]
      ++ value_arguments;
      invocation = process.invocation "${dbus}/bin/dbus-run-session" arguments;
      environment.XDG_DATA_DIRS = "${dconf}/share";
    in
    process.step "gtk_interface" (invocation // { inherit environment; }) { };
  settings_entry = directory: source: {
    path = ".config/${directory}/settings.ini";
    source = "${source}";
  };
  style_template = readFile ./foreign_code/gtk.css;
  activation_bus = ./foreign_code/activation_bus.conf;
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
  receivers = [
    preferences
    ports.flavors.display.portals
  ];
  settings = structure "gtk" {
    widget_theme = field widget_theme_structure { default = { }; };
    portal = field (type.option type.derivation) {
      default = xdg-desktop-portal-gtk;
    };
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
      inherit (dependencies) desktop;
      exceptions = node.appearance;
      theme_concern = concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = exceptions.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      theme = theme_concern.value;
      cursor_concern = concern {
        port = ports.flavors.appearance.cursor;
        interface = dependencies.cursor;
        exception = exceptions.cursor;
        path = [
          "appearance"
          "cursor"
        ];
      };
      cursor = cursor_concern.value;
      icons_concern = concern {
        port = ports.flavors.appearance.icons;
        interface = dependencies.icons;
        exception = exceptions.icons;
        path = [
          "appearance"
          "icons"
        ];
      };
      icons = icons_concern.value;
      font_concern = concern {
        port = ports.flavors.appearance.fonts.text;
        interface = dependencies.fonts.text;
        exception = exceptions.fonts.text;
        path = [
          "appearance"
          "fonts"
          "text"
        ];
      };
      font = font_concern.value;
      monospace_concern = concern {
        port = ports.flavors.appearance.fonts.monospace;
        interface = dependencies.fonts.monospace;
        exception = exceptions.fonts.monospace;
        path = [
          "appearance"
          "fonts"
          "monospace"
        ];
      };
      monospace_font = monospace_concern.value;
      theme_presence = theme != null;
      theme_mode = theme.mode;
      dark_preference = if theme_mode == "dark_mode" then "1" else "0";
      dark_line = "gtk-application-prefer-dark-theme=${dark_preference}";
      dark_lines = optional theme_presence dark_line;
      font_name = mapNullable font_text font;
      monospace_name = mapNullable font_text monospace_font;
      cursor_name = if cursor == null then null else cursor.name;
      cursor_size = if cursor == null then null else toString cursor.size;
      icons_name = if icons == null then null else icons.name;
      inherit (settings) widget_theme portal;
      widget_mode = if theme_presence then theme_mode else "light_mode";
      widget_theme_name = widget_theme.names.${widget_mode};
      accent = if theme_presence then theme.identity.accent else null;
      accent_color = if elem accent accent_names then accent else null;
      portal_backends = map portal_backend (optional (portal != null) portal);
      settings_entries = stated_entries [
        (nameValuePair "gtk-theme-name" widget_theme_name)
        (nameValuePair "gtk-cursor-theme-name" cursor_name)
        (nameValuePair "gtk-cursor-theme-size" cursor_size)
        (nameValuePair "gtk-icon-theme-name" icons_name)
        (nameValuePair "gtk-font-name" font_name)
      ];
      second_version_lines = map second_version_line settings_entries ++ dark_lines;
      second_version_settings = writeText "gtkrc-2.0" (
        line_text second_version_lines
      );
      settings_lines = [
        "[Settings]"
      ]
      ++ dark_lines
      ++ map settings_line settings_entries;
      settings_file = writeText "settings.ini" (line_text settings_lines);
      style = writeText "gtk.css" (
        cymenixos.appearance.palette_text theme.palette style_template
      );
      style_files = optionals theme_presence [
        (style_entry "gtk-3.0" style)
        (style_entry "gtk-4.0" style)
      ];
      scheme_names = {
        dark_mode = "prefer-dark";
        light_mode = "default";
      };
      color_scheme = if theme_presence then scheme_names.${theme_mode} else null;
      interface_entries = stated_entries [
        (nameValuePair "gtk-theme" widget_theme_name)
        (nameValuePair "font-name" font_name)
        (nameValuePair "monospace-font-name" monospace_name)
        (nameValuePair "cursor-theme" cursor_name)
        (nameValuePair "icon-theme" icons_name)
        (nameValuePair "color-scheme" color_scheme)
        (nameValuePair "accent-color" accent_color)
      ];
      size_entries = stated_entries [
        (nameValuePair "cursor-size" cursor_size)
      ];
      value_arguments =
        concatMap text_arguments interface_entries
        ++ concatMap integer_arguments size_entries;
      steps = optional (value_arguments != [ ]) (interface_step value_arguments);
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
      errors =
        theme_concern.errors
        ++ cursor_concern.errors
        ++ icons_concern.errors
        ++ font_concern.errors
        ++ monospace_concern.errors;
      contributions = [
        (contribution preferences {
          programs = [
            hicolor-icon-theme
            dconf
            desktop_entry
          ]
          ++ widget_theme.packages;
          files = [
            (settings_entry "gtk-2.0" second_version_settings)
            (settings_entry "gtk-3.0" settings_file)
            (settings_entry "gtk-4.0" settings_file)
          ]
          ++ style_files;
          session = { inherit variables; };
          activation = { inherit steps; };
        })
        (contribution ports.flavors.display.portals {
          backends = portal_backends;
        })
      ];
    };
}
