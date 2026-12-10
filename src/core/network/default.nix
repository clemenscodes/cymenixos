{ module_system }:
let
  inherit (builtins)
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
  firewall_opening = structure.specification (structure "firewall opening" {
    protocol = field (type.enumeration [
      "transmission_control_protocol"
      "user_datagram_protocol"
    ]) { };
    port = field type.integer { };
    interface = field (type.option type.text) { default = null; };
  }) { errors = interface_errors; };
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
  wifi_network = structure "wifi network" {
    name = field type.text { };
    passphrase = field wifi_passphrase { };
    priority = field type.integer { default = 0; };
    addressing = field addressing { default = { }; };
  };
  wifi_settings = structure "wifi" {
    networks = field (type.map wifi_network) { default = { }; };
    secret_file = field (type.option type.text) { default = null; };
  };
  ethernet_network = structure "ethernet network" {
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
