{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ports
    structure
    type
    ;
  inherit (structure) field list_field;
  rescue = structure "flash rescue" {
    authorized_keys = list_field type.text;
    port = field type.integer { default = 22; };
  };
  signature = structure "flash signature" {
    public_keys = list_field type.text;
    signer = field (type.option type.text) { default = null; };
  };
  protection = structure "flash protection" {
    configuration = field type.text { };
    lock = field type.boolean { default = false; };
  };
  menu = structure "flash menu" {
    superuser = field type.text { default = "owner"; };
    password_hash = field type.text { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    bootloader = type.option (type.adapter ports.system.startup.bootloader);
  };
  settings = structure "flash" {
    payload_name = field type.text { default = "fallback/payload"; };
    rescue = field rescue { default = { }; };
    signature = field signature { default = { }; };
    menu = field (type.option menu) { default = null; };
    protection = field (type.option protection) { default = null; };
  };
  interface = structure "flash interface" {
    writer = field type.derivation { };
  };
}
