{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    linux
    port
    presence
    structure
    type
    ;
  inherit (structure) field;
in
port {
  adapter_cost = cost.migration;
  presence = presence.requirement;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "users" {
    accounts = field (type.map linux.structures.login.login) { default = { }; };
  };
}
