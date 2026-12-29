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
  inherit (cymenixos.process.structures) invocation;
in
port {
  adapters = cardinality.multiple "program";
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "program" {
    invocations = list_field invocation;
    handoff = field invocation { };
    rescue = field (type.option invocation) { default = null; };
    paths = list_field type.text;
    output = field (type.enumeration [
      "log"
      "console"
    ]) { default = "log"; };
  };
}
