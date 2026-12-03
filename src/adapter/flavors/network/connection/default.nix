{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cost
    network
    port
    ports
    structure
    type
    ;
  name_resolution = type.option (
    type.adapter ports.flavors.network.names.resolution
  );
  device_kind = type.enumeration [
    "ethernet"
    "wifi"
    "wwan"
  ];
in
port {
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  dependencies = { inherit name_resolution; };
  settings = structure "connection" {
    managed_device_kinds = structure.field (type.list device_kind) {
      default = [
        "wwan"
        "wifi"
        "ethernet"
      ];
    };
    wifi = structure.field network.structures.wifi.settings {
      default = { };
    };
  };
}
