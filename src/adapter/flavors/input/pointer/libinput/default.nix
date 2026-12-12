{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    ports
    ;
in
adapter {
  port = ports.flavors.input.pointer;
  name = "libinput";
  implementation =
    { node, ... }:
    {
      interface = {
        inherit (node)
          acceleration
          scrolling
          tapping
          handedness
          typing
          middle_button
          click
          ;
      };
    };
}
