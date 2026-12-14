{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
in
port {
  adapters = cardinality.multiple "disk";
  adapter_cost = cost.installation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "disk" {
    serial = field type.text { cost = cost.installation; };
    namespace = field (type.option type.integer) {
      default = null;
      cost = cost.installation;
    };
    bus =
      field
        (type.enumeration [
          "sata"
          "nvme"
          "virtio"
          "usb"
        ])
        {
          default = "sata";
          cost = cost.installation;
        };
  };
}
