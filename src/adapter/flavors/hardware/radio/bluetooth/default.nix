{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  mode = type.enumeration [
    "dual_mode"
    "basic_rate"
    "low_energy"
  ];
  controller = structure "bluetooth controller" {
    mode = field mode { default = "dual_mode"; };
    fast_connection = field type.boolean { default = false; };
    automatic_power = field type.boolean { default = false; };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "bluetooth" {
    controller = field controller { default = { }; };
  };
}
