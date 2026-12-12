{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    filter
    foldl'
    listToAttrs
    ;
  inherit (packages)
    lib
    writeText
    xdg-desktop-portal
    ;
  inherit (lib)
    concatStrings
    mapAttrsToList
    optional
    unique
    ;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
  inherit (ports.flavors.display) portals;
  inherit (portals.reception.structure.fields) backends;
  inherit (structure) field;
  backend_line =
    interface: backend_names:
    "${interface}=${concatStringsSep ";" backend_names}\n";
  backend_name = backend: backend.name;
  default_presence = backend: backend.interfaces == [ ];
  interface_backends =
    table: backend:
    let
      interface_entry = interface: {
        name = interface;
        value = (table.${interface} or [ ]) ++ [ backend.name ];
      };
      entries = map interface_entry backend.interfaces;
    in
    table // listToAttrs entries;
  preference_text =
    file_backends:
    let
      default_names = map backend_name (filter default_presence file_backends);
      interfaces = foldl' interface_backends { } file_backends;
      default_lines = optional (default_names != [ ]) (
        backend_line "default" default_names
      );
      interface_lines = mapAttrsToList backend_line interfaces;
    in
    concatStrings ([ "[preferred]\n" ] ++ default_lines ++ interface_lines);
  preference_file = file_name: file_backends: {
    path = "/etc/xdg/xdg-desktop-portal/${file_name}";
    source = "${writeText file_name (preference_text file_backends)}";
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
  port = portals;
  name = "xdg_desktop_portal";
  receivers = [ ports.flavors.base.hierarchy ];
  settings = structure "xdg_desktop_portal" {
    frontend = field type.derivation { default = xdg-desktop-portal; };
    inherit backends;
    opening = field openings { default = "application"; };
  };
  implementation =
    { settings, contributions, ... }:
    let
      portal_opening = settings.opening == "portal";
      received_backends = contribution.values [ "backends" ] contributions;
      all_backends = unique (settings.backends ++ received_backends);
      desktop_backend = backend: backend.desktop != null;
      generic_backend = backend: backend.desktop == null;
      generic_backends = filter generic_backend all_backends;
      desktop_name = backend: backend.desktop;
      desktops = unique (map desktop_name (filter desktop_backend all_backends));
      desktop_file =
        desktop:
        let
          own_backend = backend: backend.desktop == desktop;
          own_backends = filter own_backend all_backends;
        in
        preference_file "${desktop}-portals.conf" (own_backends ++ generic_backends);
      generic_files = optional (generic_backends != [ ]) (
        preference_file "portals.conf" generic_backends
      );
      configuration_files = map desktop_file desktops ++ generic_files;
      backend_package = backend: backend.package;
      backend_packages = unique (map backend_package all_backends);
    in
    {
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = [ settings.frontend ] ++ backend_packages;
          inherit configuration_files;
          session_variables = optional portal_opening opening_variable;
        })
      ];
    };
}
