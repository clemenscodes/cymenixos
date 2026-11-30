{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
in
port {
  adapter_cost = cost.installation;
  entry = "partition";
  markers = [ core.authority.machine_marker ];
  settings = structure "partition" {
    position = structure.field type.integer { cost = cost.installation; };
    size = structure.field (type.option type.text) {
      default = null;
      cost = cost.installation;
    };
    purpose = structure.field core.storage.structures.partition_purpose {
      default = "data";
      cost = cost.installation;
    };
    encryption =
      structure.field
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
