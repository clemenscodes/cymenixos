{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field option_field;
  inherit (cymenixos.process.structures) duration;
  settlement = structure "device settlement" {
    time_bound = option_field duration;
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.reboot;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "devices" {
    rules = field (type.map type.text) { default = { }; };
    settlement = field settlement { default = { }; };
  };
  reception.structure = cymenixos.linux.structures.services.device_work;
  interface = structure "devices interface" { };
}
