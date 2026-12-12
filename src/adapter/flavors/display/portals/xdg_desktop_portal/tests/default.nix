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
  contributions =
    value: backends:
    (portals.implementation {
      node = { };
      settings = fill value;
      contributions = [ { inherit backends; } ];
    }).contributions;
  hierarchy = value: backends: (head (contributions value backends)).value;
  file_sources =
    value: backends:
    let
      file_entry = file: {
        name = file.path;
        value = file.source;
      };
    in
    listToAttrs (map file_entry (hierarchy value backends).configuration_files);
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
    name = "the portals open applications and name no backend by default";
    outcome = {
      inherit (fill { }) opening backends;
    };
    expectation = {
      opening = "application";
      backends = [ ];
    };
  }
  {
    name = "the portals contribute to the hierarchy of the base alone";
    outcome = map (contribution: contribution.receiver.key) (contributions { } [ ]);
    expectation = [ "flavors.(flavor).base.hierarchy" ];
  }
  {
    name = "the portals install their frontend and every backend they name or receive";
    outcome = map (backends: (hierarchy machine_backends backends).programs) [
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
    outcome = (hierarchy { } [ ]).configuration_files;
    expectation = [ ];
  }
  {
    name = "the backend a session contributes for its desktop comes before every other backend";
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
    name = "the portals set no variable while applications open files";
    outcome = (hierarchy { } [ ]).session_variables;
    expectation = [ ];
  }
  {
    name = "the portals open files through the portal when their setting requests it";
    outcome = (hierarchy { opening = "portal"; } [ ]).session_variables;
    expectation = [
      {
        name = "NIXOS_XDG_OPEN_USE_PORTAL";
        value = "1";
      }
    ];
  }
  {
    name = "an opening that is no application and no portal is a mismatch";
    outcome = errors { opening = "browser"; };
    expectation = [ "type_mismatch" ];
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
    name = "a backend the toolkits of two users contribute alike counts once";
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
