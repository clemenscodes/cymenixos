{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    startup
    structure
    type
    ;
  inherit (structure) field list_field;
in
port {
  adapters = cardinality.required;
  adapter_cost = cost.reboot;
  markers = [
    authority.machine_marker
    startup.kernel_marker
  ];
  settings = structure "kernel" {
    parameters = list_field type.text;
    tunables = field (type.map type.text) { default = { }; };
    firmware_entry = field type.boolean { default = false; };
  };
  interface = structure "kernel interface" {
    interface = structure.field type.text { };
    image = structure.field type.text { };
    parameters = structure.field (type.list type.text) { };
  };
}
