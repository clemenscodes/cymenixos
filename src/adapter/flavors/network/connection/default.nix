{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    attrValues
    elem
    filter
    ;
  inherit (cymenixos)
    authority
    cardinality
    cost
    error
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
  connection = structure "connection" {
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
    ethernet = structure.field network.structures.ethernet.settings {
      default = { };
    };
  };
  fixed_address =
    stated_network:
    let
      addressing = stated_network.addressing or { };
    in
    addressing.fixed_address_version_4.address or null;
  address_presence = address: address != null;
  address_errors =
    { value, path, ... }:
    let
      wired_networks = attrValues (value.ethernet.networks or { });
      wired_addresses = filter address_presence (map fixed_address wired_networks);
      wifi_networks = value.wifi.networks or { };
      concurrence =
        profile_name:
        let
          wifi_network = wifi_networks.${profile_name};
          address = fixed_address wifi_network;
          precedence = wifi_network.cable_precedence or false;
        in
        address != null && elem address wired_addresses && !precedence;
      address_error =
        profile_name:
        error.mismatch.type {
          path = path ++ [
            "wifi"
            "networks"
            profile_name
            "cable_precedence"
          ];
          expectation =
            "true, since a wired network states its fixed address "
            + fixed_address wifi_networks.${profile_name};
          finding = "false";
        };
      concurrent_names = filter concurrence (attrNames wifi_networks);
    in
    map address_error concurrent_names;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  dependencies = {
    inherit name_resolution;
    network_interfaces = type.option (
      type.collection ports.system.hardware.network_interfaces
    );
  };
  settings = structure.specification connection { errors = address_errors; };
  interface = structure "connection interface" {
    wired_fixed_address =
      structure.field (type.option network.structures.fixed_address)
        {
          default = null;
        };
  };
}
