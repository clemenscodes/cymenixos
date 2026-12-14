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
  inherit (structure) field list_field;
  inherit (cymenixos.network.structures) firewall;
  connection_tracking = structure "firewall connection tracking" {
    strictness = field type.boolean { default = true; };
  };
  reverse_path = structure "firewall reverse path" {
    filter = field (type.option (
      type.enumeration [
        "strictness"
        "looseness"
      ]
    )) { default = "strictness"; };
  };
  input = structure "firewall input" {
    policy = field (type.enumeration [
      "drop"
      "rejection"
    ]) { default = "drop"; };
  };
  forwarding = structure "firewall forwarding" {
    policy = field (type.enumeration [
      "acceptance"
      "drop"
      "rejection"
    ]) { default = "acceptance"; };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "firewall" {
    openings = list_field firewall.opening;
    connection_tracking = field connection_tracking { default = { }; };
    reverse_path = field reverse_path { default = { }; };
    interfaces = field firewall.interfaces { default = { }; };
    echo_request = field type.boolean { default = true; };
    input = field input { default = { }; };
    forwarding = field forwarding { default = { }; };
  };
}
