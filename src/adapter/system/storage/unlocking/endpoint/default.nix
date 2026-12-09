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
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.reboot;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    unlocking = type.adapter ports.system.storage.unlocking;
  };
  settings = structure "endpoint" {
    authorized_keys = list_field type.text;
    port = field type.integer { default = 22; };
    host_key_source = field type.text {
      default = "/var/lib/dropbear/initramfs_host_key";
    };
    host_key_store = field (type.enumeration [
      "early_file"
      "trusted_platform_module"
    ]) { default = "early_file"; };
    sealing_index = field type.integer { default = 20709376; };
  };
}
