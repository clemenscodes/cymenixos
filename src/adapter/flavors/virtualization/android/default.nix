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
  inherit (structure) field;
  optional_integer = type.option type.integer;
  size = structure "android display size" {
    width = field optional_integer { default = null; };
    height = field optional_integer { default = null; };
  };
  display = structure "android display" {
    density = field optional_integer { default = null; };
    size = field size { default = { }; };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "android" {
    display = field display { default = { }; };
  };
}
