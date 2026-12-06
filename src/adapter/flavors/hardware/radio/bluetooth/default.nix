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
  connection_states = type.enumeration [
    "normal_connection"
    "fast_connection"
  ];
  power_states = type.enumeration [
    "manual_control"
    "automation"
  ];
  controller = structure "bluetooth controller" {
    mode = field mode { default = "dual_mode"; };
    connection = field connection_states { default = "normal_connection"; };
    power = field power_states { default = "manual_control"; };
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
