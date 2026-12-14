{ cymenixos, ... }:
let
  inherit (cymenixos) filling process type;
  programs = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = programs.settings;
        inherit value;
      }
    );
  handoff = process.invocation "/usr/bin/daemon" [ "--foreground" ];
  filled = filling {
    type = programs.settings;
    value = { inherit handoff; };
  };
in
[
  {
    name = "every program is an entry named by its program";
    outcome = programs.entry;
    expectation = "program";
  }
  {
    name = "the programs of a flavor are an option";
    outcome = programs.adapters.name;
    expectation = "multiple";
  }
  {
    name = "a change of a program needs an activation";
    outcome = programs.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the programs belong to the machine";
    outcome = map marker_name programs.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a program has no invocations and no rescue unless it states them";
    outcome = {
      inherit (filled) invocations rescue;
    };
    expectation = {
      invocations = [ ];
      rescue = null;
    };
  }
  {
    name = "a program writes its output to its log unless it states otherwise";
    outcome = filled.output;
    expectation = "log";
  }
  {
    name = "a program that reports to the console conforms";
    outcome = errors {
      inherit handoff;
      output = "console";
    };
    expectation = [ ];
  }
  {
    name = "an output that is neither the log nor the console is a mismatch";
    outcome = errors {
      inherit handoff;
      output = "printer";
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a program with its handoff conforms";
    outcome = errors { inherit handoff; };
    expectation = [ ];
  }
  {
    name = "a program with invocations and a rescue conforms";
    outcome = errors {
      inherit handoff;
      invocations = [ handoff ];
      rescue = handoff;
    };
    expectation = [ ];
  }
  {
    name = "a program without the invocation it hands off to misses a field";
    outcome = errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "an invocation of a program without its program misses a field";
    outcome = errors {
      inherit handoff;
      invocations = [ { arguments = [ ]; } ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a handoff of a program that is no invocation is a mismatch";
    outcome = errors { handoff = "/usr/bin/daemon"; };
    expectation = [ "type_mismatch" ];
  }
]
