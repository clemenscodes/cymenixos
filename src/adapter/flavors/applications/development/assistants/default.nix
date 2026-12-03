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
  entry = "assistant";
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "assistant" {
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
    instructions = field (type.option type.text) { default = null; };
  };
  interface = structure "assistant interface" {
    agent_server = field (type.option invocation) { default = null; };
  };
}
