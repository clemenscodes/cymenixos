{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (cymenixos.region.structures) formats format_settings;
  inherit (structure) field;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "locale" {
    language_tag = field type.text { };
    formats = field format_settings { default = { }; };
  };
  interface = structure "locale interface" {
    language_tag = field type.text { };
    formats = field formats { };
    paper = field type.text { };
    archive = field type.text { };
  };
}
