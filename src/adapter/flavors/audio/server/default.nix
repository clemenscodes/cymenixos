{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  protocol = type.enumeration [
    "pulseaudio"
    "alsa"
    "jack"
  ];
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  interface = structure "audio server interface" {
    protocols = field (type.list protocol) { };
  };
}
