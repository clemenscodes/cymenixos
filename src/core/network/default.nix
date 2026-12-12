{ module_system }:
let
  inherit (builtins)
    all
    filter
    length
    match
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
      trusted = value.trusted or [ ];
      interface_conformity = interface: match interface_pattern interface != null;
      trusted_error = error.mismatch.type {
        path = path ++ [ "trusted" ];
        expectation = "names of interfaces, such as wg0 or podman*";
        finding = "the texts ${toString trusted}";
      };
    in
    if all interface_conformity trusted then [ ] else [ trusted_error ];
  firewall_interfaces = structure.specification (structure "firewall interfaces" {
    trusted = list_field type.text;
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
        expectation = "a first port no greater than the last port";
        finding = "the range ${toString range.first} to ${toString range.last}";
      };
      source_error = error.mismatch.type {
        path = path ++ [ "sources" ];
        expectation = "addresses or networks of version 4 or 6, such as 192.168.1.0/24";
        finding = "the texts ${toString sources}";
      };
      port_conformity = port_presence != range_presence;
      range_conformity = !range_presence || range.first <= range.last;
      source_list_conformity = all source_conformity sources;
    in
    (if port_conformity then [ ] else [ port_error ])
    ++ (if range_conformity then [ ] else [ range_error ])
    ++ (if source_list_conformity then [ ] else [ source_error ]);
  opening_errors = arguments: interface_errors arguments ++ port_errors arguments;
  port_range = structure "port range" {
    first = field type.integer { };
    last = field type.integer { };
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
  addressing_method = type.enumeration [
    "automatic"
    "link_local"
    "shared"
    "disabled"
  ];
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
  passphrase_sources = [
    "file"
    "variable"
  ];
  variable_pattern = "[A-Za-z_][A-Za-z0-9_]*";
  passphrase_errors =
    { value, path, ... }:
    let
      source_presence = source: (value.${source} or null) != null;
      stated_sources = filter source_presence passphrase_sources;
      variable = value.variable or null;
      variable_conformity =
        variable == null || match variable_pattern variable != null;
      source_error = error.mismatch.type {
        inherit path;
        expectation = "exactly one source of the passphrase, its file or its variable";
        finding = "${toString (length stated_sources)} sources";
      };
      variable_error = error.mismatch.type {
        path = path ++ [ "variable" ];
        expectation = "the name of a variable of the file of secrets, such as home_psk";
        finding = "the text ${variable}";
      };
      source_errors = if length stated_sources == 1 then [ ] else [ source_error ];
      variable_errors = if variable_conformity then [ ] else [ variable_error ];
    in
    source_errors ++ variable_errors;
  wifi_passphrase = structure.specification (structure "wifi passphrase" {
    file = field (type.option type.text) { default = null; };
    variable = field (type.option type.text) { default = null; };
  }) { errors = passphrase_errors; };
  network_start = type.enumeration [
    "automatic"
    "manual"
  ];
  wifi_network = structure "wifi network" {
    name = field type.text { };
    passphrase = field wifi_passphrase { };
    key_management = field (type.enumeration [
      "pre_shared_key"
      "simultaneous_authentication_of_equals"
    ]) { default = "pre_shared_key"; };
    visibility = field (type.enumeration [
      "broadcast"
      "concealment"
    ]) { default = "broadcast"; };
    start = field network_start { default = "automatic"; };
    priority = field type.integer { default = 0; };
    addressing = field addressing { default = { }; };
  };
  wifi_settings = structure "wifi" {
    networks = field (type.map wifi_network) { default = { }; };
    secret_file = field (type.option type.text) { default = null; };
  };
  ethernet_network = structure "ethernet network" {
    start = field network_start { default = "automatic"; };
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
in
{
  structures = {
    firewall = {
      opening = firewall_opening;
      inherit port_range;
      interfaces = firewall_interfaces;
      work = firewall_work;
    };
    inherit addressing;
    wifi = {
      network = wifi_network;
      passphrase = wifi_passphrase;
      settings = wifi_settings;
    };
    ethernet = {
      network = ethernet_network;
      settings = ethernet_settings;
    };
    tunnel.route = tunnel_route;
  };
}
