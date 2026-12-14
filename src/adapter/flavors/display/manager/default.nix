{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ports
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports.flavors) display;
  automatic_login = structure "automatic login" {
    account = field type.text { };
    session = field type.text { };
    repetition = field type.boolean { default = false; };
  };
  switch_field = field (type.option type.boolean) { default = null; };
  memory = structure "manager memory" {
    account = switch_field;
    session = switch_field;
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    sessions = type.map (type.adapter display.sessions);
  };
  settings = structure "manager" {
    automatic_login = field (type.option automatic_login) { default = null; };
    memory = field memory { default = { }; };
  };
}
