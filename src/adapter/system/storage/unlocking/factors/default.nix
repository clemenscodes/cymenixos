{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (cymenixos.startup.structures) early_kernel;
  sealing = structure "factor sealing" {
    salt = structure.field type.text { };
    recipients = structure.field (type.map type.text) { default = { }; };
  };
  key = structure "factor key" {
    origin = structure.field (type.enumeration [
      "console"
      "file"
      "card"
      "firmware"
    ]) { };
    path = structure.field (type.option type.text) { default = null; };
    source = structure.field (type.option type.text) { default = null; };
    secret_name = structure.field (type.option type.text) { default = null; };
    decryption = structure.field (type.option type.text) { default = null; };
    relying_party = structure.field (type.option type.text) { default = null; };
    salt = structure.field (type.option type.text) { default = null; };
    card_fingerprints = structure.field (type.map type.text) { default = { }; };
    sealing = structure.field (type.option sealing) { default = null; };
    measurement = structure.field (type.option type.text) { default = null; };
    modules = structure.list_field type.text;
  };
  assertion = structure "factor assertion" {
    challenge = structure.field type.text { };
    text = structure.field type.text { };
    contents = structure.list_field type.text;
    programs = structure.list_field type.text;
  };
in
port {
  adapters = cardinality.multiple "factor";
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  interface = structure "factor interface" {
    key = structure.field key { };
    assertion = structure.field (type.option assertion) { default = null; };
    kernel = structure.field early_kernel { default = { }; };
  };
}
