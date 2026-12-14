{ core, platform }:
let
  inherit (core.module_system) filling;
  inherit (platform.structures.shell) initialization;
in
[
  {
    name = "an initialization of a shell states no text of any language by default";
    outcome =
      (filling {
        type = initialization;
        value.body.z_shell = "body";
      }).body;
    expectation = {
      posix_shell = null;
      bourne_again_shell = null;
      z_shell = "body";
      friendly_interactive_shell = null;
    };
  }
]
