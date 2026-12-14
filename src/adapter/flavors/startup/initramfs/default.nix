{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    ports
    structure
    type
    ;
  inherit (structure) field;
in
port {
  adapters = cardinality.required;
  adapter_cost = cost.reboot;
  markers = [ authority.machine_marker ];
  dependencies = {
    kernel = type.adapter ports.flavors.startup.kernel;
  };
  settings = structure "initramfs" {
    rescue = field (type.option (type.enumeration [ "shell" ])) {
      default = null;
    };
  };
  interface = structure "initramfs interface" {
    image = field type.text { };
    modules = field (type.list type.text) { default = [ ]; };
  };
}
