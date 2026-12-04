{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    presence
    structure
    type
    ;
  key = structure "factor key" {
    origin = structure.field (type.enumeration [
      "console"
      "file"
      "card"
    ]) { };
    path = structure.field (type.option type.text) { default = null; };
    source = structure.field (type.option type.text) { default = null; };
    relying_party = structure.field (type.option type.text) { default = null; };
    salt = structure.field (type.option type.text) { default = null; };
  };
in
port {
  adapter_cost = cost.activation;
  entry = "factor";
  presence = presence.requirement;
  markers = [ cymenixos.authority.machine_marker ];
  interface = structure "factor interface" {
    key = structure.field key { };
  };
}
