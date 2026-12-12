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
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  dependencies = {
    login = type.option (type.adapter ports.flavors.session.login);
    audio = type.map (type.adapter ports.flavors.session.audio);
    graphics = type.map (type.adapter ports.flavors.hardware.graphics);
    region = type.map (type.adapter ports.flavors.region);
  };
  settings = structure "remote desktop" {
    region = structure.field cymenixos.region.structures.exception {
      default = { };
    };
  };
}
