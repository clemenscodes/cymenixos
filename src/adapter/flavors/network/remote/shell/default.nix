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
    file = field type.text { default = "/etc/ssh/ssh_host_ed25519_key"; };
    comment = field (type.option type.text) { default = null; };
  };
  login = structure "shell login" {
    password = field (type.enumeration [
      "refusal"
      "acceptance"
    ]) { default = "refusal"; };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "shell" {
    ports = field (type.list type.integer) { default = [ 22 ]; };
    host_key = field host_key { default = { }; };
    authorized_keys = field (type.map (type.list type.text)) {
      default = { };
    };
    login = field login { default = { }; };
  };
}
