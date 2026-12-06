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
  inherit (structure) list_field;
in
port {
  adapters = cardinality.multiple "shell";
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "shell" {
    program_directories = list_field type.text;
  };
}
