{ module_system }:
let
  inherit (builtins) match;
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
  wifi_addressing = structure "wifi addressing" {
    internet_protocol_version_4 = field addressing_method {
      default = "automatic";
    };
    internet_protocol_version_6 = field addressing_method {
      default = "automatic";
    };
  };
  wifi_network = structure "wifi network" {
    name = field type.text { };
    passphrase_file = field type.text { };
    priority = field type.integer { default = 0; };
    addressing = field wifi_addressing { default = { }; };
  };
  wifi_settings = structure "wifi" {
    networks = field (type.map wifi_network) { default = { }; };
    secret_file = field (type.option type.text) { default = null; };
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
    wifi = {
      addressing = wifi_addressing;
      network = wifi_network;
      settings = wifi_settings;
    };
    tunnel.route = tunnel_route;
  };
}
