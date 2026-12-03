{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    concatStringsSep
    elemAt
    head
    length
    ;
  inherit (cymenixos)
    filling
    type
    ;
  lib = {
    concatStrings = concatStringsSep "";
    mapAttrsToList =
      transformation: attributes:
      map (name: transformation name attributes.${name}) (attrNames attributes);
    optional = condition: element: if condition then [ element ] else [ ];
  };
  packages = {
    inherit lib;
    writeText = _: text: text;
    xdg-desktop-portal = "/portal";
    xdg-desktop-portal-gtk = "/portal-gtk";
    xdg-desktop-portal-hyprland = "/portal-hyprland";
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
    value:
    (portals.implementation {
      node = { };
      settings = fill value;
    }).contributions;
  hierarchy = value: (head (contributions value)).value;
  stated_preference = {
    desktop = null;
    backends = {
      defaults = [ "gtk" ];
      interfaces = {
        "org.freedesktop.impl.portal.FileChooser" = [
          "gtk"
          "kde"
        ];
      };
    };
  };
  preference_file = value: elemAt (hierarchy value).configuration_files 0;
in
[
  {
    name = "the portals open applications and prefer Hyprland by default";
    outcome = {
      inherit (fill { }) opening;
      preferences = map (preference: preference.desktop) (fill { }).preferences;
    };
    expectation = {
      opening = "application";
      preferences = [ "hyprland" ];
    };
  }
  {
    name = "the portals contribute to the hierarchy of the base alone";
    outcome = map (contribution: contribution.receiver.key) (contributions { });
    expectation = [ "flavors.(flavor).base.hierarchy" ];
  }
  {
    name = "the portals install their frontend and both backends";
    outcome = (hierarchy { }).programs;
    expectation = [
      "/portal"
      "/portal-hyprland"
      "/portal-gtk"
    ];
  }
  {
    name = "the preference of Hyprland is a file of its own below /etc/xdg";
    outcome = (preference_file { }).path;
    expectation = "/etc/xdg/xdg-desktop-portal/hyprland-portals.conf";
  }
  {
    name = "the preference of Hyprland prefers Hyprland and then GTK";
    outcome = (preference_file { }).source;
    expectation = "[preferred]\ndefault=hyprland;gtk\n";
  }
  {
    name = "a preference without a desktop is the file portals.conf";
    outcome = (preference_file { preferences = [ stated_preference ]; }).path;
    expectation = "/etc/xdg/xdg-desktop-portal/portals.conf";
  }
  {
    name = "a preference lists a line for every interface after its default";
    outcome = (preference_file { preferences = [ stated_preference ]; }).source;
    expectation = ''
      [preferred]
      default=gtk
      org.freedesktop.impl.portal.FileChooser=gtk;kde
    '';
  }
  {
    name = "no preference yields no file";
    outcome = length (hierarchy { preferences = [ ]; }).configuration_files;
    expectation = 0;
  }
  {
    name = "the portals set no variable while applications open files";
    outcome = (hierarchy { }).session_variables;
    expectation = [ ];
  }
  {
    name = "the portals open files through the portal when their preference requests it";
    outcome = (hierarchy { opening = "portal"; }).session_variables;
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
    name = "a preference without its backends misses a field";
    outcome = errors { preferences = [ { desktop = "hyprland"; } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a preference with a desktop and its backends conforms";
    outcome = errors {
      preferences = [
        {
          desktop = "sway";
          backends.defaults = [ "wlr" ];
        }
      ];
    };
    expectation = [ ];
  }
  {
    name = "a backend of the portals that is no derivation is a mismatch";
    outcome = errors { backends = [ "gtk" ]; };
    expectation = [ "type_mismatch" ];
  }
]
