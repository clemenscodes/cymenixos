{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    ports
    startup
    structure
    type
    ;
  inherit (structure) field list_field;
  module_settings = structure "initramfs modules" {
    start = list_field type.text;
    demand = list_field type.text;
  };
in
port {
  adapters = cardinality.required;
  adapter_cost = cost.reboot;
  markers = [ authority.machine_marker ];
  dependencies = {
    kernel = type.adapter ports.flavors.startup.kernel;
  };
  reception.structure = startup.structures.work.early;
  settings = structure "initramfs" {
    modules = field module_settings { default = { }; };
    rescue = field (type.enumeration [
      "omission"
      "shell"
    ]) { default = "omission"; };
  };
  interface = structure "initramfs interface" {
    image = field type.text { };
    modules = field type.text { };
  };
}
