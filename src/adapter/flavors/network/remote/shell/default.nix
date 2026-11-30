{ core, ... }:
let
  inherit (core.module_system)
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
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.machine_marker ];
  settings = structure "shell" {
    ports = field (type.list type.integer) { default = [ 22 ]; };
    host_key = field host_key { default = { }; };
    authorized_keys = field (type.map (type.list type.text)) {
      default = { };
    };
  };
}
