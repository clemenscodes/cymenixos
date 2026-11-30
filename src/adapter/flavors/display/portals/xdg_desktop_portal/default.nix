{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) concatStringsSep;
  inherit (packages)
    lib
    writeText
    xdg-desktop-portal
    xdg-desktop-portal-gtk
    xdg-desktop-portal-hyprland
    ;
  inherit (lib) concatStrings mapAttrsToList optional;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  backend_settings = structure "portal preference backends" {
    defaults = field (type.list type.text) { };
    interfaces = field (type.map (type.list type.text)) { default = { }; };
  };
  preference = structure "portal preference" {
    desktop = field (type.option type.text) { default = null; };
    backends = field backend_settings { };
  };
  default_preferences = [
    {
      desktop = "hyprland";
      backends = {
        defaults = [
          "hyprland"
          "gtk"
        ];
        interfaces = { };
      };
    }
  ];
  backend_line =
    interface: backend_names:
    "${interface}=${concatStringsSep ";" backend_names}\n";
  preference_file =
    portal_preference:
    let
      inherit (portal_preference) desktop backends;
      file_name =
        if desktop == null then "portals.conf" else "${desktop}-portals.conf";
      default_line = backend_line "default" backends.defaults;
      interface_lines = mapAttrsToList backend_line backends.interfaces;
      text = concatStrings (
        [
          "[preferred]\n"
          default_line
        ]
        ++ interface_lines
      );
    in
    {
      path = "/etc/xdg/xdg-desktop-portal/${file_name}";
      source = "${writeText file_name text}";
    };
  openings = type.enumeration [
    "application"
    "portal"
  ];
  opening_variable = {
    name = "NIXOS_XDG_OPEN_USE_PORTAL";
    value = "1";
  };
in
adapter {
  port = ports.flavors.display.portals;
  name = "xdg_desktop_portal";
  receivers = [ ports.flavors.base.hierarchy ];
  settings = structure "xdg_desktop_portal" {
    frontend = field type.derivation { default = xdg-desktop-portal; };
    backends = field (type.list type.derivation) {
      default = [
        xdg-desktop-portal-hyprland
        xdg-desktop-portal-gtk
      ];
    };
    preferences = field (type.list preference) {
      default = default_preferences;
    };
    opening = field openings { default = "application"; };
  };
  implementation =
    { settings, ... }:
    let
      portal_opening = settings.opening == "portal";
    in
    {
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = [ settings.frontend ] ++ settings.backends;
          configuration_files = map preference_file settings.preferences;
          session_variables = optional portal_opening opening_variable;
        })
      ];
    };
}
