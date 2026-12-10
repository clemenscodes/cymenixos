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
  module_settings = structure "kernel modules" {
    start = list_field type.text;
    configuration = field type.text { default = ""; };
    refusals = field (type.list type.text) { default = [ "snd_pcsp" ]; };
  };
in
port {
  adapters = cardinality.required;
  adapter_cost = cost.reboot;
  markers = [ authority.machine_marker ];
  reception.structure = startup.structures.work.kernel;
  settings = structure "kernel" {
    parameters = list_field type.text;
    modules = field module_settings { default = { }; };
    tunables = field (type.map type.text) { default = { }; };
    firmware_entry = field type.boolean { default = false; };
  };
  interface = structure "kernel interface" {
    image = structure.field type.text { };
    modules = structure.field type.derivation { };
    parameters = structure.field (type.list type.text) { };
  };
}
