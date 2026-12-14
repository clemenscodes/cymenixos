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
  authorities = type.enumeration [
    "account"
    "machine"
  ];
  guests = structure "hypervisor guests" {
    trusted_platform_module = field type.boolean { default = true; };
    directory_sharing = field type.boolean { default = true; };
    device_redirection = field type.boolean { default = true; };
  };
  gateway = structure "hypervisor network gateway" {
    address = field type.text { };
    prefix = field type.integer { };
  };
  leases = structure "hypervisor network leases" {
    first_address = field type.text { };
    last_address = field type.text { };
  };
  network = structure "hypervisor network" {
    bridge = field type.text { };
    gateway = field gateway { };
    leases = field (type.option leases) { default = null; };
    automation = field type.boolean { default = true; };
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "hypervisor" {
    authority = field authorities { default = "account"; };
    guests = field guests { default = { }; };
    networks = field (type.map network) { default = { }; };
  };
}
