{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cost
    port
    presence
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
  adapter_cost = cost.activation;
  presence = presence.option;
  markers = [ authority.machine_marker ];
  settings = structure "android" {
    display = field display { default = { }; };
  };
}
