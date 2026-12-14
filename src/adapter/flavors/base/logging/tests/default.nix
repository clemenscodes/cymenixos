{ cymenixos, ... }:
let
  inherit (builtins) attrNames map;
  inherit (cymenixos) filling process type;
  logging = import ../. { inherit cymenixos; };
  recorder = process.invocation "/usr/bin/recorder" [ ];
  interface = { inherit recorder; };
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
    name = "a flavor may leave its logging out";
    outcome = logging.adapters.name;
    expectation = "optional";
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
    name = "the logging names no directory and rotates its logs as its program does by default";
    outcome = filling {
      type = logging.settings;
      value = { };
    };
    expectation.rotation = {
      size = null;
      count = null;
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
    name = "the logging offers its recorder alone, never a directory of a system";
    outcome = attrNames logging.interface.fields;
    expectation = [ "recorder" ];
  }
  {
    name = "an interface with a recorder conforms";
    outcome = interface_errors interface;
    expectation = [ ];
  }
  {
    name = "an interface with a directory is refused";
    outcome = interface_errors (interface // { directory = "/var/log"; });
    expectation = [ "field_excess" ];
  }
  {
    name = "a recorder that is text is no invocation";
    outcome = interface_errors (interface // { recorder = "svlogd"; });
    expectation = [ "type_mismatch" ];
  }
]
