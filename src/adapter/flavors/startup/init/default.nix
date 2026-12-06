{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    ports
    services
    structure
    type
    ;
in
port {
  adapters = cardinality.required;
  adapter_cost = cost.reboot;
  markers = [ authority.machine_marker ];
  dependencies.logging = type.option (type.adapter ports.flavors.base.logging);
  reception.structure = services.structures.work.system;
  interface = structure "init interface" {
    program = structure.field type.text { };
  };
}
