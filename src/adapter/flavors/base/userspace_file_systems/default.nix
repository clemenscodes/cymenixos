{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    presence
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
  adapter_cost = cost.activation;
  presence = presence.option;
  markers = [ core.authority.machine_marker ];
  settings = structure "userspace file systems" {
    mount_sharing = field sharing_scopes { default = "account"; };
  };
}
