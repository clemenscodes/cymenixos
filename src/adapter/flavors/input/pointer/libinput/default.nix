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
  kernel_interfaces = [ "linux" ];
  implementation =
    { node, ... }:
    {
      interface = {
        inherit (node)
          acceleration
          natural_scrolling
          tapping
          handedness
          typing
          middle_button
          click
          ;
      };
    };
}
