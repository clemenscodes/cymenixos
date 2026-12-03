{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cost
    port
    structure
    type
    ;
  pool_servers = [ "pool.ntp.org" ];
in
port {
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "synchronization" {
    servers = structure.field (type.list type.text) { default = pool_servers; };
  };
}
