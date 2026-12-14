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
  inherit (ports.system.storage.pools) partitions;
  file = structure "swap file" {
    path = structure.field type.text { cost = cost.reboot; };
    size = structure.field (type.option type.text) {
      default = null;
      cost = cost.installation;
    };
  };
  installation = structure "swap installation" {
    probe = structure.field type.text { };
    creation = structure.field type.text { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.reboot;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    partition_file_systems = type.map (type.adapter partitions.filesystem);
    volume_file_systems = type.map (
      type.adapter partitions.subpool.volumes.filesystem
    );
  };
  settings = structure "swap" {
    file = structure.field file { cost = cost.reboot; };
    resumption = structure.field type.boolean {
      default = false;
      cost = cost.reboot;
    };
  };
  interface = structure "swap interface" {
    installation = structure.field (type.option installation) {
      default = null;
    };
  };
}
