{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field list_field;
  modifier = structure "modifier" { key = field type.text { }; };
  tap = structure "tap" {
    key = field type.text { };
    timeout_milliseconds = field type.integer { default = 120; };
  };
  modifier_map = structure "modifier map" {
    name = field type.text { };
    key = field type.text { };
    modifier = field modifier { };
    tap = field tap { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "remapping" {
    modifier_maps = list_field modifier_map;
  };
}
