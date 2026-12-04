{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cost
    port
    ports
    presence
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
  adapter_cost = cost.reboot;
  presence = presence.requirement;
  markers = [ authority.machine_marker ];
  dependencies = {
    kernel = type.adapter ports.flavors.startup.kernel;
  };
  reception.structure = startup.structures.work.early;
  settings = structure "initramfs" {
    modules = field module_settings { default = { }; };
  };
  interface = structure "initramfs interface" {
    image = field type.text { };
    modules = field type.text { };
  };
}
