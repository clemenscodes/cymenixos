{ cymenixos, ... }:
let
  inherit (builtins)
    any
    attrValues
    readFile
    replaceStrings
    toString
    ;
  inherit (packages) lib swaynotificationcenter writeText;
  inherit (cymenixos)
    adapter
    contribution
    error
    packages
    ports
    ;
  inherit (ports.flavors.session) desktop;
  swaync_file = name: source: {
    path = ".config/swaync/${name}";
    inherit source;
  };
  bus_service = name: {
    path = ".local/share/dbus-1/services/${name}";
    source = "${swaynotificationcenter}/share/dbus-1/services/${name}";
  };
  bus_services = map bus_service [
    "org.erikreider.swaync.service"
    "org.erikreider.swaync.cc.service"
  ];
  palette_template = readFile ./foreign_code/palette.css;
  default_colors = readFile ./foreign_code/colors.css;
  style_template = readFile ./foreign_code/style.css;
in
adapter {
  port = desktop.notifications;
  name = "swaync";
  receivers = [ ports.preferences ];
  implementation =
    { node, dependencies, ... }:
    let
      service_presence = panel: panel.notification_service == "presence";
      panel_service_presence = any service_presence (attrValues dependencies.panels);
      service_errors = lib.optional panel_service_presence (
        error.collision.notification_service {
          path = [ "adapter" ];
          inherit (desktop.panel) key;
        }
      );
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
      text_font_concern = cymenixos.concern {
        port = ports.flavors.appearance.fonts.text;
        interface = dependencies.fonts.text;
        exception = node.appearance.fonts.text;
        path = [
          "appearance"
          "fonts"
          "text"
        ];
      };
      text_font = text_font_concern.value;
      font = text_font.family or "sans-serif";
      font_size =
        if text_font == null then
          ""
        else
          "    font-size: ${toString text_font.size}pt;";
      theme_colors = cymenixos.appearance.palette_text theme.palette palette_template;
      colors = if theme == null then default_colors else theme_colors;
      style = writeText "style.css" (
        replaceStrings [ "@colors@" "@font@" "@font_size@" ] [ colors font font_size ]
          style_template
      );
    in
    {
      errors = service_errors ++ theme_concern.errors ++ text_font_concern.errors;
      contributions = [
        (contribution ports.preferences {
          programs = [ swaynotificationcenter ];
          files = [
            (swaync_file "config.json" "${./foreign_code/config.json}")
            (swaync_file "style.css" "${style}")
          ]
          ++ bus_services;
        })
      ];
    };
}
