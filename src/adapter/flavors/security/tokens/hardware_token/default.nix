{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  signature = structure "hardware token signature" {
    image_program = structure.option_field type.text;
    file_program = structure.option_field type.text;
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  interface = structure "hardware token interface" {
    pkcs11_module = structure.option_field type.text;
    decryption_program = structure.option_field type.text;
    signature = structure.field signature { default = { }; };
  };
}
