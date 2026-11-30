{ core, ports, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  inherit (core.process.structures) invocation;
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "prompt" {
    appearance = field core.appearance.structures.exception { default = { }; };
  };
  interface = structure "prompt interface" {
    rendering = field invocation { };
  };
}
