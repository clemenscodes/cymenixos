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
  entry = "assistant";
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "assistant" {
    appearance = field core.appearance.structures.exception { default = { }; };
    instructions = field (type.option type.text) { default = null; };
  };
  interface = structure "assistant interface" {
    agent_server = field (type.option invocation) { default = null; };
  };
}
