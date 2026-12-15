{ module_system, secrets }:
let
  inherit (builtins)
    all
    attrValues
    filter
    head
    match
    sort
    toString
    ;
  inherit (module_system) error structure type;
  inherit (structure) field list_field;
  interface_pattern = "[A-Za-z0-9_.-]{1,15}[*]?";
  interface_errors =
    { value, path, ... }:
    let
      interface = value.interface or null;
      absence = interface == null;
      conformity = absence || match interface_pattern interface != null;
      interface_error = error.mismatch.type {
        path = path ++ [ "interface" ];
        expectation = "the name of an interface, such as virbr0 or podman*";
        finding = "the text ${interface}";
      };
    in
    if conformity then [ ] else [ interface_error ];
  trusted_errors =
    { value, path, ... }:
    let
      trusted = value.trusted_names or [ ];
      interface_conformity = interface: match interface_pattern interface != null;
      trusted_error = error.mismatch.type {
        path = path ++ [ "trusted_names" ];
        expectation = "names of interfaces, such as wg0 or podman*";
        finding = "the texts ${toString trusted}";
      };
    in
    if all interface_conformity trusted then [ ] else [ trusted_error ];
  firewall_interfaces = structure.specification (structure "firewall interfaces" {
    trusted_names = list_field type.text;
  }) { errors = trusted_errors; };
  source_pattern = "([0-9.]+|[0-9A-Fa-f:.]*:[0-9A-Fa-f:.]*)(/[0-9]{1,3})?";
  source_conformity = source: match source_pattern source != null;
  port_errors =
    { value, path, ... }:
    let
      port = value.port or null;
      range = value.range or null;
      port_presence = port != null;
      range_presence = range != null;
      sources = value.sources or [ ];
      port_error = error.mismatch.type {
        inherit path;
        expectation = "exactly one of a port and a range of ports";
        finding =
          if port_presence then "a port and a range" else "neither a port nor a range";
      };
      range_error = error.mismatch.type {
        path = path ++ [ "range" ];
        expectation = "a start port no greater than the end port";
        finding = "the range ${toString range.start} to ${toString range.end}";
      };
      source_error = error.mismatch.type {
        path = path ++ [ "sources" ];
        expectation = "addresses or networks of version 4 or 6, such as 192.168.1.0/24";
        finding = "the texts ${toString sources}";
      };
      port_conformity = port_presence != range_presence;
      range_conformity = !range_presence || range.start <= range.end;
      source_list_conformity = all source_conformity sources;
    in
    (if port_conformity then [ ] else [ port_error ])
    ++ (if range_conformity then [ ] else [ range_error ])
    ++ (if source_list_conformity then [ ] else [ source_error ]);
  opening_errors = arguments: interface_errors arguments ++ port_errors arguments;
  port_range = structure "port range" {
    start = field type.integer { };
    end = field type.integer { };
  };
  firewall_opening = structure.specification (structure "firewall opening" {
    protocol = field (type.enumeration [
      "transmission_control_protocol"
      "user_datagram_protocol"
    ]) { };
    port = field (type.option type.integer) { default = null; };
    range = field (type.option port_range) { default = null; };
    interface = field (type.option type.text) { default = null; };
    sources = list_field type.text;
  }) { errors = opening_errors; };
  firewall_work = structure "firewall work" {
    bridges = list_field type.text;
    openings = list_field firewall_opening;
  };
  addressing_method = type.option (
    type.enumeration [
      "automatic"
      "link_local"
      "shared"
    ]
  );
  fixed_address = structure "fixed address" {
    address = field type.text { };
    gateway = field type.text { };
    name_servers = list_field type.text;
  };
  addressing = structure "addressing" {
    internet_protocol_version_4 = field addressing_method {
      default = "automatic";
    };
    internet_protocol_version_6 = field addressing_method {
      default = "automatic";
    };
    fixed_address_version_4 = field (type.option fixed_address) {
      default = null;
    };
  };
  name_errors =
    { value, path, ... }:
    let
      plain_presence = (value.name or null) != null;
      secret_presence = (value.secret_name or null) != null;
      name_error = error.mismatch.type {
        inherit path;
        expectation = "exactly one name of the network, its name or its secret name";
        finding = if plain_presence then "both" else "neither";
      };
    in
    if plain_presence != secret_presence then [ ] else [ name_error ];
  wifi_network = structure.specification (structure "wifi network" {
    name = field (type.option type.text) { default = null; };
    secret_name = field (type.option secrets.structures.secret) { default = null; };
    passphrase = field secrets.structures.secret { };
    key_management = field (type.enumeration [
      "pre_shared_key"
      "simultaneous_peer_authentication"
    ]) { default = "pre_shared_key"; };
    concealment = field type.boolean { default = false; };
    automatic_connection = field type.boolean { default = true; };
    cable_precedence = field type.boolean { default = false; };
    priority = field type.integer { default = 0; };
    addressing = field addressing { default = { }; };
  }) { errors = name_errors; };
  wifi_settings = structure "wifi" {
    networks = field (type.map wifi_network) { default = { }; };
  };
  ethernet_network = structure "ethernet network" {
    automatic_connection = field type.boolean { default = true; };
    priority = field type.integer { default = 0; };
    addressing = field addressing { default = { }; };
  };
  ethernet_settings = structure "ethernet" {
    networks = field (type.map ethernet_network) { default = { }; };
  };
  tunnel_route = structure "tunnel route" {
    destination = field type.text { };
    metric = field type.integer { };
  };
  network_fixed_address =
    network: (network.addressing or { }).fixed_address_version_4 or null;
  fixed_address_presence = network: network_fixed_address network != null;
  priority_order = first: second: (first.priority or 0) > (second.priority or 0);
  wired_fixed_address =
    networks:
    let
      fixed_networks = sort priority_order (
        filter fixed_address_presence (attrValues networks)
      );
    in
    if fixed_networks == [ ] then
      null
    else
      network_fixed_address (head fixed_networks);
in
{
  inherit wired_fixed_address fixed_address_presence;
  structures = {
    firewall = {
      opening = firewall_opening;
      inherit port_range;
      interfaces = firewall_interfaces;
      work = firewall_work;
    };
    inherit addressing fixed_address;
    wifi = {
      network = wifi_network;
      settings = wifi_settings;
    };
    ethernet = {
      network = ethernet_network;
      settings = ethernet_settings;
    };
    tunnel.route = tunnel_route;
  };
}
