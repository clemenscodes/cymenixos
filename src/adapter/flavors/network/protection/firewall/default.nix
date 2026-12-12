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
  connection_tracking = type.enumeration [
    "strictness"
    "tolerance"
  ];
  reverse_path = structure "firewall reverse path" {
    filter = field (type.enumeration [
      "strictness"
      "looseness"
      "absence"
    ]) { default = "strictness"; };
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
  echo_request = type.enumeration [
    "acceptance"
    "refusal"
  ];
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "firewall" {
    openings = list_field firewall.opening;
    connection_tracking = field connection_tracking {
      default = "strictness";
    };
    reverse_path = field reverse_path { default = { }; };
    interfaces = field firewall.interfaces { default = { }; };
    echo_request = field echo_request { default = "acceptance"; };
    input = field input { default = { }; };
    forwarding = field forwarding { default = { }; };
  };
  reception.structure = firewall.work;
}
