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
  commands = structure "userspace file systems commands" {
    unmounting = field type.text { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "userspace file systems" {
    mount_sharing = field sharing_scopes { default = "account"; };
  };
  interface = structure "userspace file systems interface" {
    commands = field commands { };
  };
}
