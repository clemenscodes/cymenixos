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
  inherit (structure) field;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.reboot;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    unlocking = type.adapter ports.system.storage.unlocking;
  };
  settings = structure "endpoint" {
    account = field (type.option type.text) { default = null; };
    port = field type.integer { default = 22; };
    host_key_source = field (type.option type.text) {
      default = null;
    };
    host_key_store = field (type.enumeration [
      "early_file"
      "trusted_platform_module"
    ]) { default = "early_file"; };
  };
}
