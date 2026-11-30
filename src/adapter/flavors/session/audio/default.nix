{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  clock = structure "session audio clock" {
    rate = field type.integer { default = 48000; };
    quantum = field type.integer { default = 1024; };
    allowed_rates = field (type.list type.integer) { default = [ 48000 ]; };
  };
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  settings = structure "session audio" {
    clock = field clock { default = { }; };
  };
}
