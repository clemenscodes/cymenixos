{ core, platform }:
let
  inherit (core.module_system) filling type;
  inherit (platform.structures.boot) files;
in
[
  {
    name = "the boot files of Linux live in /boot/cymenixos on the root by default";
    outcome = filling {
      type = files;
      value = { };
    };
    expectation = {
      directory = "/boot/cymenixos";
      mount_point = "/";
    };
  }
  {
    name = "a mount point of the boot files is a text, never a number";
    outcome = map (stated_error: stated_error.variant) (
      type.errors {
        type = files;
        value.mount_point = 1;
      }
    );
    expectation = [ "type_mismatch" ];
  }
]
