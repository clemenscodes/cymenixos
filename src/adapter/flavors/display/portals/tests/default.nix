{ cymenixos, ... }:
let
  inherit (builtins) derivation head removeAttrs;
  inherit (cymenixos)
    filling
    type
    ;
  portals = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
  type_errors =
    structure_type: value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = structure_type;
        inherit value;
      }
    );
  errors = type_errors portals.settings;
  channel_errors = type_errors cymenixos.linux.structures.channels.portals;
  gtk_backend = {
    package = derivation {
      name = "portal-gtk";
      system = "x86_64-linux";
      builder = "/bin/sh";
    };
    name = "gtk";
  };
  filled_channel = filling {
    type = cymenixos.linux.structures.channels.portals;
    value.backends = [ gtk_backend ];
  };
  filled_backend = head filled_channel.backends;
in
[
  {
    name = "the portals of a flavor are an option";
    outcome = portals.adapters.name;
    expectation = "optional";
  }
  {
    name = "a change of the portals needs an activation";
    outcome = portals.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the portals belong to the machine";
    outcome = map marker_name portals.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the portals need no setting of the port";
    outcome = errors { };
    expectation = [ ];
  }
  {
    name = "a setting of the port of the portals is unknown";
    outcome = errors { extra = 1; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a backend serves every desktop and the default of every interface by default";
    outcome = {
      inherit (filled_backend) desktop interfaces;
    };
    expectation = {
      desktop = null;
      interfaces = [ ];
    };
  }
  {
    name = "a backend states its desktop and its interfaces";
    outcome = channel_errors {
      backends = [
        (
          gtk_backend
          // {
            desktop = "hyprland";
            interfaces = [ "org.freedesktop.impl.portal.FileChooser" ];
          }
        )
      ];
    };
    expectation = [ ];
  }
  {
    name = "a backend without its package misses a field";
    outcome = channel_errors {
      backends = [ (removeAttrs gtk_backend [ "package" ]) ];
    };
    expectation = [ "field_absence" ];
  }
]
