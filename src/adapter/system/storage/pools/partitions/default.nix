{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  inherit (cymenixos.storage.structures) preservation;
in
port {
  adapter_cost = cost.installation;
  entry = "partition";
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "partition" {
    position = field type.integer { cost = cost.installation; };
    size = field type.text {
      default = "100%";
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
    preservation = field (type.option preservation) {
      default = null;
      cost = cost.installation;
    };
  };
}
