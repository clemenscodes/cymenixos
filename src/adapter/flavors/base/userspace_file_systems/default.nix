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
  sharing_scopes = type.enumeration [
    "account"
    "machine"
  ];
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "userspace file systems" {
    mount_sharing = field sharing_scopes { default = "account"; };
  };
}
