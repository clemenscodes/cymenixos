{ packages, ... }:
let
  inherit (builtins) match;
  inherit (packages) callPackage writeShellScriptBin;
  cymenixos_stub = writeShellScriptBin "cymenixos" "";
  capability_wrapper = callPackage ../. { cymenixos = cymenixos_stub; };
  wrapper = capability_wrapper {
    name = "gamescope";
    program = "/nix/store/example-gamescope/bin/gamescope";
  };
  target_line = "cymenixos wrapper target %s";
in
[
  {
    name = "a wrapper of capabilities is named for the program it wraps";
    outcome = wrapper.name;
    expectation = "capability-wrapper-gamescope";
  }
  {
    name = "a wrapper of capabilities ends with the line of its target";
    outcome =
      match ".*${target_line}.*example-gamescope.*" wrapper.buildPhase != null;
    expectation = true;
  }
]
