{ cymenixos, ... }:
let
  inherit (cymenixos)
    type
    ;
  sessions = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
  type_errors =
    structure_type: value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = structure_type;
        inherit value;
      }
    );
  errors = type_errors sessions.settings;
  interface_errors = type_errors sessions.interface;
in
[
  {
    name = "the sessions of a flavor are an option";
    outcome = sessions.adapters.name;
    expectation = "multiple";
  }
  {
    name = "a change of the sessions needs an activation";
    outcome = sessions.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the sessions belong to the machine";
    outcome = map marker_name sessions.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the sessions need no setting of the port";
    outcome = errors { };
    expectation = [ ];
  }
  {
    name = "a setting of the port of the sessions is unknown";
    outcome = errors { extra = 1; };
    expectation = [ "field_excess" ];
  }
  {
    name = "every session is an entry named by its session";
    outcome = sessions.entry;
    expectation = "session";
  }
  {
    name = "a session offers the command of its start";
    outcome = interface_errors { start.command = "/usr/bin/Hyprland"; };
    expectation = [ ];
  }
  {
    name = "a start without its command misses a field";
    outcome = interface_errors { start = { }; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a start knows no desktop entry";
    outcome = interface_errors {
      start = {
        command = "/usr/bin/Hyprland";
        desktop_entry = "hyprland.desktop";
      };
    };
    expectation = [ "field_excess" ];
  }
]
