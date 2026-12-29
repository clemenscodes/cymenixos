{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  signing = structure "signature signing" {
    image = structure.field (type.option type.text) { default = null; };
    file = structure.field (type.option type.text) { default = null; };
  };
  verification = structure "signature verification" {
    text = structure.field type.text { };
    programs = structure.list_field type.text;
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.installation;
  markers = [ cymenixos.authority.machine_marker ];
  interface = structure "signature interface" {
    image = structure.field (type.option type.text) { default = null; };
    certificates = structure.list_field type.text;
    digests = structure.list_field type.text;
    exchange_keys = structure.list_field type.text;
    platform_key = structure.field (type.option type.text) { default = null; };
    platform_update = structure.field (type.option type.text) { default = null; };
    signing = structure.field signing { default = { }; };
    verification = structure.field (type.option verification) {
      default = null;
    };
  };
}
