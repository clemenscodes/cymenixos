{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ports
    structure
    type
    ;
  inherit (structure) field;
  menu_settings = structure "bootloader menu" {
    timeout = field type.integer { default = 5; };
  };
  file_settings = structure "bootloader files" {
    retention = field (type.option type.integer) { default = 3; };
  };
in
port {
  adapters = cardinality.required;
  adapter_cost = cost.migration;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    flavors = type.collection ports.flavors;
  };
  settings = structure "bootloader" {
    menu = field menu_settings { default = { }; };
    files = field file_settings { default = { }; };
  };
}
