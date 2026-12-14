{ cymenixos }:
let
  inherit (cymenixos) filling;
  inherit (cymenixos.tree.families."flavors/applications/chromium_runtime")
    command_line
    ;
in
[
  {
    name = "the command line of Electron states no argument and no feature by default";
    outcome = filling {
      type = command_line;
      value = { };
    };
    expectation = {
      arguments = [ ];
      features = {
        activations = [ ];
        deactivations = [ ];
      };
    };
  }
]
