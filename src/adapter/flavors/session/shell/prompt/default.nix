{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    ports
    structure
    type
    ;
  inherit (structure) field;
  inherit (cymenixos.process.structures) invocation;
in
port {
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "prompt" {
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
  };
  interface = structure "prompt interface" {
    rendering = field invocation { };
  };
}
