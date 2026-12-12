{ cymenixos, ... }:
let
  inherit (builtins) attrNames map;
  inherit (cymenixos) filling process type;
  logging = import ../. { inherit cymenixos; };
  recorder = process.invocation "/usr/bin/recorder" [ ];
  interface = {
    inherit recorder;
    directory = "/var/log";
  };
  interface_errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = logging.interface;
        inherit value;
      }
    );
in
[
  {
    name = "every flavor with a base requires its logging";
    outcome = logging.presence.name;
    expectation = "requirement";
  }
  {
    name = "replacing the logging costs an activation";
    outcome = logging.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the logging has no entry and no dependency";
    outcome = {
      inherit (logging) entry dependencies;
    };
    expectation = {
      entry = null;
      dependencies = { };
    };
  }
  {
    name =
      "the logging keeps its logs below /var/log and rotates them as its program does"
      + " by default";
    outcome = filling {
      type = logging.settings;
      value = { };
    };
    expectation = {
      directory = "/var/log";
      rotation = {
        size = null;
        count = null;
      };
    };
  }
  {
    name = "a rotation whose size is a bare integer is no size";
    outcome = map (entry: entry.variant) (
      type.errors {
        type = logging.settings;
        value.rotation.size = 1000000;
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the logging offers its recorder and the directory of the logs";
    outcome = attrNames logging.interface.fields;
    expectation = [
      "directory"
      "recorder"
    ];
  }
  {
    name = "an interface with a recorder and a directory conforms";
    outcome = interface_errors interface;
    expectation = [ ];
  }
  {
    name = "an interface without its directory misses a field";
    outcome = interface_errors { inherit recorder; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a recorder that is text is no invocation";
    outcome = interface_errors (interface // { recorder = "svlogd"; });
    expectation = [ "type_mismatch" ];
  }
]
