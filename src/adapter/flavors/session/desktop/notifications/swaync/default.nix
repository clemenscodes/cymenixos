{ cymenixos, ... }:
let
  inherit (builtins)
    filter
    fromJSON
    readFile
    replaceStrings
    toJSON
    toString
    ;
  inherit (lib) getExe;
  inherit (packages)
    lib
    libnotify
    swaynotificationcenter
    writeText
    ;
  inherit (cymenixos)
    adapter
    error
    packages
    ports
    process
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports.flavors.session) desktop;
  swaync_file = name: source: {
    path = ".config/swaync/${name}";
    inherit source;
  };
  bus_service = name: {
    inherit name;
    invocation = process.invocation (getExe swaynotificationcenter) [ ];
  };
  bus_services = map bus_service [
    "org.freedesktop.Notifications"
    "org.erikreider.swaync.cc"
  ];
  palette_template = readFile ./foreign_code/palette.css;
  default_colors = readFile ./foreign_code/colors.css;
  style_template = readFile ./foreign_code/style.css;
  base_configuration = fromJSON (readFile ./foreign_code/config.json);
  default_radii = {
    surface = 5;
    default_action = 7;
    action = 10;
  };
  theme_radii = radius: {
    surface = radius;
    default_action = radius;
    action = radius;
  };
  corner_radii =
    theme:
    let
      radius = theme.shape.corner_radius or null;
    in
    if radius == null then default_radii else theme_radii radius;
  seconds = expiry: if expiry == null then 0 else expiry.milliseconds / 1000;
  urgencies = [
    "low_urgency"
    "normal_urgency"
    "critical_urgency"
  ];
  fractional_expiry =
    expiry: urgency:
    let
      duration = expiry.${urgency};
      inherit (duration) milliseconds;
    in
    duration != null
    && (milliseconds < 1000 || milliseconds / 1000 * 1000 != milliseconds);
  expiry_error =
    expiry: urgency:
    error.mismatch.type {
      path = [
        "expiry"
        urgency
        "milliseconds"
      ];
      expectation = "an expiry of whole seconds, at least one, as swaync counts seconds";
      finding = "${toString expiry.${urgency}.milliseconds} milliseconds";
    };
  expiry_errors =
    expiry: map (expiry_error expiry) (filter (fractional_expiry expiry) urgencies);
  configuration_values =
    node: settings:
    let
      inherit (node) expiry position;
      inherit (settings) center images;
    in
    base_configuration
    // {
      "positionX" = position.horizontal_alignment;
      "positionY" = position.vertical_alignment;
      "control-center-margin-top" = center.margin.top_edge;
      "control-center-margin-bottom" = center.margin.bottom_edge;
      "control-center-margin-right" = center.margin.right_edge;
      "control-center-margin-left" = center.margin.left_edge;
      "notification-body-image-height" = images.body.height;
      "notification-body-image-width" = images.body.width;
      "timeout" = seconds expiry.normal_urgency;
      "timeout-low" = seconds expiry.low_urgency;
      "timeout-critical" = seconds expiry.critical_urgency;
      "control-center-width" = center.size.width;
      "control-center-height" = center.size.height;
      "notification-window-width" = node.popup.width;
      "transition-time" = node.transition.milliseconds;
      inherit (center) widgets;
    };
  margin = structure "swaync center margin" {
    top_edge = field type.integer { default = 0; };
    bottom_edge = field type.integer { default = 0; };
    left_edge = field type.integer { default = 0; };
    right_edge = field type.integer { default = 0; };
  };
  center_size = structure "swaync center size" {
    width = field type.integer { default = 500; };
    height = field type.integer { default = 600; };
  };
  center = structure "swaync center" {
    size = field center_size { default = { }; };
    margin = field margin { default = { }; };
    widgets = field (type.list type.text) {
      default = [
        "inhibitors"
        "title"
        "dnd"
        "notifications"
      ];
    };
  };
  body_image = structure "swaync body image" {
    width = field type.integer { default = 200; };
    height = field type.integer { default = 100; };
  };
  images = structure "swaync images" {
    body = field body_image { default = { }; };
  };
  notification_probe =
    cymenixos.tree.families."flavors/session/desktop/notification_probe";
in
adapter {
  port = desktop.notifications;
  name = "swaync";
  settings = structure "swaync" {
    center = field center { default = { }; };
    images = field images { default = { }; };
  };
  kernel_interfaces = [ "linux" ];
  realizations = [
    "home"
    "bus"
    "notifications"
  ];
  required_realizations = [ "bus" ];
  implementation =
    {
      node,
      settings,
      dependencies,
      entries,
      ...
    }:
    let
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
      radii = corner_radii theme;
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
        (toString node.transition.milliseconds)
        (toString radii.surface)
        (toString radii.default_action)
        (toString radii.action)
      ];
      style = writeText "style.css" (
        replaceStrings placeholders replacements style_template
      );
      configuration = writeText "config.json" (
        toJSON (configuration_values node settings)
      );
    in
    {
      errors =
        expiry_errors node.expiry ++ theme_concern.errors ++ text_font_concern.errors;
      interface = {
        sender = "${libnotify}/bin/notify-send";
        realization = {
          notifications = [ { sender = "${libnotify}/bin/notify-send"; } ];
          home = [
            {
              programs = [ swaynotificationcenter ];
              files = [
                (swaync_file "config.json" "${configuration}")
                (swaync_file "style.css" "${style}")
              ];
              probes = notification_probe.probes {
                account = entries.user;
                service_name = "swaync";
                owner_pattern = "swaync";
              };
            }
          ];
          bus = [ { session.services = bus_services; } ];
        };
      };
    };
}
