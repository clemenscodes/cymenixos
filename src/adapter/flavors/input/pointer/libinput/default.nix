{ core, ports, ... }:
let
  inherit (core.module_system) adapter;
in
adapter {
  port = ports.flavors.input.pointer;
  name = "libinput";
  implementation =
    { node, ... }:
    {
      interface = { inherit (node) acceleration scrolling; };
    };
}
