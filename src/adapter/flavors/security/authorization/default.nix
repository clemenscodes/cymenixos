{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    permission
    port
    ports
    presence
    structure
    type
    ;
  factor_port = ports.flavors.security.authentication.factors;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    factors = type.option (type.collection factor_port);
    login = type.option (type.adapter ports.flavors.session.login);
  };
  settings = permission.structures.authorization;
  reception.structure = cymenixos.linux.structures.permission.work;
  reception.presence = presence.requirement;
  interface = structure "authorization interface" {
    grants = structure.list_field permission.structures.grant_record;
    mechanism = structure.field permission.structures.mechanism { };
  };
}
