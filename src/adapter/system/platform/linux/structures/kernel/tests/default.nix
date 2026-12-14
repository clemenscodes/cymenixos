{ core, platform }:
let
  inherit (core.module_system) filling type;
  inherit (platform.structures.kernel) modules;
in
[
  {
    name = "a kernel of Linux loads no module, states no options and refuses snd_pcsp by default";
    outcome = filling {
      type = modules;
      value = { };
    };
    expectation = {
      start = [ ];
      configuration = "";
      refusals = [ "snd_pcsp" ];
    };
  }
  {
    name = "a module of a kernel of Linux is a name, never a path";
    outcome = map (stated_error: stated_error.variant) (
      type.errors {
        type = modules;
        value.start = [ 1 ];
      }
    );
    expectation = [ "type_mismatch" ];
  }
]
