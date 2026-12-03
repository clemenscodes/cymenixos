{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
in
port {
  adapter_cost = cost.installation;
  entry = "partition";
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "partition" {
    position = field type.integer { cost = cost.installation; };
    size = field (type.option type.text) {
      default = null;
      cost = cost.installation;
    };
    purpose = field cymenixos.storage.structures.partition_purpose {
      default = "data";
      cost = cost.installation;
    };
    encryption =
      field
        (type.enumeration [
          "plaintext"
          "ciphertext"
        ])
        {
          default = "plaintext";
          cost = cost.installation;
        };
  };
}
