{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    concatStringsSep
    elem
    foldl'
    head
    listToAttrs
    ;
  inherit (cymenixos)
    filling
    type
    ;
  unique_addition =
    list: element: if elem element list then list else list ++ [ element ];
  lib = {
    concatStrings = concatStringsSep "";
    mapAttrsToList =
      transformation: attributes:
      map (name: transformation name attributes.${name}) (attrNames attributes);
    optional = condition: element: if condition then [ element ] else [ ];
    unique = foldl' unique_addition [ ];
  };
  packages = {
    inherit lib;
    writeText = _: text: text;
    xdg-desktop-portal = "/portal";
  };
  portals = import ../. {
    cymenixos = cymenixos // {
      inherit packages;
    };
  };
  fill =
    value:
    filling {
      type = portals.settings;
      inherit value;
    };
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = portals.settings;
        inherit value;
      }
    );
  realization_roots =
    value: backends:
    (portals.implementation {
      node = { };
      settings = fill value;
      dependencies.realizations.portals = [
        {
          path = [ "session" ];
          entry_names = { };
          value = { inherit backends; };
        }
      ];
    }).interface.realization.root;
  root_work = value: backends: head (realization_roots value backends);
  file_sources =
    value: backends:
    let
      file_entry = file: {
        name = file.path;
        value = file.source;
      };
    in
    listToAttrs (map file_entry (root_work value backends).configuration_files);
  hyprland_backend = {
    package = "/portal-hyprland";
    name = "hyprland";
    desktop = "hyprland";
    interfaces = [ ];
  };
  gtk_backend = {
    package = "/portal-gtk";
    name = "gtk";
    desktop = null;
    interfaces = [ ];
  };
  chooser_backend = {
    package = "/portal-termfilechooser";
    name = "termfilechooser";
    desktop = null;
    interfaces = [ "org.freedesktop.impl.portal.FileChooser" ];
  };
  machine_backends.backends = [
    gtk_backend
    chooser_backend
  ];
  gtk_package = {
    type = "derivation";
    outPath = "/portal-gtk";
  };
  desktop_file = "/etc/xdg/xdg-desktop-portal/hyprland-portals.conf";
  generic_file = "/etc/xdg/xdg-desktop-portal/portals.conf";
in
[
  {
    name = "the portals name no backend by default";
    outcome = (fill { }).backends;
    expectation = [ ];
  }
  {
    name = "the portals offer the root of the interface linux alone";
    outcome = portals.realizations;
    expectation = [ "root" ];
  }
  {
    name = "the portals install their frontend and every backend they name or receive";
    outcome = map (backends: (root_work machine_backends backends).programs) [
      [ ]
      [ hyprland_backend ]
    ];
    expectation = [
      [
        "/portal"
        "/portal-gtk"
        "/portal-termfilechooser"
      ]
      [
        "/portal"
        "/portal-gtk"
        "/portal-termfilechooser"
        "/portal-hyprland"
      ]
    ];
  }
  {
    name = "no backend yields no file";
    outcome = (root_work { } [ ]).configuration_files;
    expectation = [ ];
  }
  {
    name = "the backend a session offers for its desktop comes before every other backend";
    outcome = (file_sources machine_backends [ hyprland_backend ]).${desktop_file};
    expectation = ''
      [preferred]
      default=hyprland;gtk
      org.freedesktop.impl.portal.FileChooser=termfilechooser
    '';
  }
  {
    name = "the backends of no desktop are the file portals.conf for every other desktop";
    outcome = (file_sources machine_backends [ hyprland_backend ]).${generic_file};
    expectation = ''
      [preferred]
      default=gtk
      org.freedesktop.impl.portal.FileChooser=termfilechooser
    '';
  }
  {
    name = "a desktop without a backend of no desktop has its file alone";
    outcome = attrNames (file_sources { } [ hyprland_backend ]);
    expectation = [ desktop_file ];
  }
  {
    name = "a file whose backends serve single interfaces alone states no default";
    outcome =
      (file_sources { backends = [ chooser_backend ]; } [ ]).${generic_file};
    expectation = ''
      [preferred]
      org.freedesktop.impl.portal.FileChooser=termfilechooser
    '';
  }
  {
    name = "the portals name no variable of the tool that opens files";
    outcome = (root_work { } [ ]) ? session_variables;
    expectation = false;
  }
  {
    name = "the way a file opens is no setting of the portals";
    outcome = errors { opening = "portal"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a backend without its name misses a field";
    outcome = errors {
      backends = [
        (removeAttrs (gtk_backend // { package = gtk_package; }) [ "name" ])
      ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a backend of the portals that is no derivation is a mismatch";
    outcome = errors { backends = [ (gtk_backend // { package = 1; }) ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a backend the toolkits of two users offer alike counts once";
    outcome =
      (file_sources { backends = [ chooser_backend ]; } [
        hyprland_backend
        gtk_backend
        gtk_backend
      ]).${desktop_file};
    expectation = ''
      [preferred]
      default=hyprland;gtk
      org.freedesktop.impl.portal.FileChooser=termfilechooser
    '';
  }
]
