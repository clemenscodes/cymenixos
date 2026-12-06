{ cymenixos, ... }:
let
  inherit (builtins) match;
  inherit (cymenixos)
    cardinality
    cost
    error
    port
    structure
    type
    ;
  inherit (structure) field;
  wake_event = type.enumeration [
    "magic_packet"
    "unicast"
    "multicast"
    "broadcast"
    "address_resolution"
    "physical_activity"
  ];
  address_pattern = "([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}";
  address_expectation = "a hardware address of six bytes in hexadecimal";
  address_errors =
    { value, path, ... }:
    let
      inherit (value) hardware_address;
      address_conformity = match address_pattern hardware_address != null;
      address_error = error.mismatch.type {
        path = path ++ [ "hardware_address" ];
        expectation = "${address_expectation}, separated by colons";
        finding = hardware_address;
      };
    in
    if address_conformity then [ ] else [ address_error ];
  interface_structure = structure "network interface" {
    hardware_address = field type.text { cost = cost.reboot; };
    wake = field (type.list wake_event) {
      default = [ ];
      cost = cost.activation;
    };
  };
in
port {
  adapters = cardinality.multiple "interface";
  adapter_cost = cost.reboot;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure.specification interface_structure {
    errors = address_errors;
  };
}
