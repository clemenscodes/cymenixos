{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    linux
    port
    structure
    type
    ;
  inherit (structure) field;
in
port {
  adapters = cardinality.required;
  adapter_cost = cost.migration;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "users" {
    accounts = field (type.map linux.structures.login.login) { default = { }; };
  };
  interface = structure "users interface" {
    accounts = field (type.list type.text) { default = [ ]; };
  };
}
