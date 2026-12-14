{ core, platform }:
let
  inherit (core.module_system) filling;
  inherit (platform.structures.storage) persisted_directory persisted_file;
in
[
  {
    name = "a persisted directory and the directory of a persisted file are of the mode 0755";
    outcome = {
      directory = filling {
        type = persisted_directory;
        value.path = "/var/lib/state";
      };
      file = filling {
        type = persisted_file;
        value.path = "/etc/machine-id";
      };
    };
    expectation = {
      directory = {
        path = "/var/lib/state";
        owner = null;
        mode = "0755";
      };
      file = {
        path = "/etc/machine-id";
        directory.mode = "0755";
      };
    };
  }
]
