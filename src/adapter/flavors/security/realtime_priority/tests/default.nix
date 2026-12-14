{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos) filling type;
  priority = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
  variant = stated_error: stated_error.variant;
  errors =
    value:
    map variant (
      type.errors {
        type = priority.settings;
        inherit value;
      }
    );
  filled = filling {
    type = priority.settings;
    value = { };
  };
in
[
  {
    name = "a realtime priority is an option of its flavor";
    outcome = priority.adapters.name;
    expectation = "optional";
  }
  {
    name = "a realtime priority has no entry";
    outcome = priority.entry;
    expectation = null;
  }
  {
    name = "a realtime priority costs an activation";
    outcome = priority.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a realtime priority belongs to the machine";
    outcome = map marker_name priority.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a realtime priority left out reaches a ceiling of 20";
    outcome = filled.ceiling;
    expectation = 20;
  }
  {
    name = "a realtime priority left out bounds a thread to 200 milliseconds";
    outcome = filled.time_bound;
    expectation.milliseconds = 200;
  }
  {
    name = "a ceiling and a time bound conform";
    outcome = errors {
      ceiling = 40;
      time_bound.milliseconds = 50;
    };
    expectation = [ ];
  }
  {
    name = "a ceiling that is text is no setting of the realtime priority";
    outcome = errors { ceiling = "high"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a time bound that is a bare integer is no duration";
    outcome = errors { time_bound = 200; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a time bound in microseconds lacks its milliseconds";
    outcome = errors { time_bound.microseconds = 200000; };
    expectation = [
      "field_excess"
      "field_absence"
    ];
  }
  {
    name = "a setting the realtime priority does not declare is refused";
    outcome = errors { nice_level = -15; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the interface offers the ceiling and the time bound";
    outcome = attrNames priority.interface.fields;
    expectation = [
      "ceiling"
      "time_bound"
    ];
  }
]
