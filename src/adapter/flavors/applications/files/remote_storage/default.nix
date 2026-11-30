{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  services = type.enumeration [ "google_drive" ];
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  settings = structure "remote storage" {
    name = field type.text { };
    service = field services { };
  };
}
