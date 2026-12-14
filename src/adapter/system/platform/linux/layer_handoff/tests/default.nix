{ cymenixos, ... }:
let
  layer_handoff = import ../. { inherit cymenixos; };
  invocation = layer_handoff "/layers/shares/store/share";
  argument_text = argument: argument.text;
in
[
  {
    name = "a layer moves to the same path below the run directory of the new root";
    outcome = builtins.tail (
      builtins.tail (map argument_text invocation.arguments)
    );
    expectation = [
      "layer-handoff"
      "/layers/shares/store/share"
      "/mnt-root/run/layers/shares/store/share"
    ];
  }
  {
    name = "the handoff mounts memory at the run directory of the new root only where none is";
    outcome =
      builtins.match ".*mountpoint --quiet /mnt-root/run.*--move.*" (
        builtins.elemAt (map argument_text invocation.arguments) 1
      ) != null;
    expectation = true;
  }
]
