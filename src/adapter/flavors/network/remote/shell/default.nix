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
  host_key = structure "shell host key" {
    file = field (type.option type.text) { default = null; };
    comment = field (type.option type.text) { default = null; };
  };
  login = structure "shell login" {
    password = field type.boolean { default = false; };
  };
  authorized_keys_field = field (type.map (type.list type.text)) {
    default = { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  interface = structure "shell interface" {
    authorized_keys = authorized_keys_field;
  };
  settings = structure "shell" {
    ports = field (type.list type.integer) { default = [ 22 ]; };
    host_key = field host_key { default = { }; };
    authorized_keys = authorized_keys_field;
    login = field login { default = { }; };
  };
}
