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
  inherit (cymenixos.linux.structures.storage) persisted_directory persisted_file;
  location = structure "persistence location" {
    pool = structure.field type.text { };
    partition = structure.field type.text { };
    volume = structure.field (type.option type.text) { default = null; };
    subvolume = structure.field (type.option type.text) { default = null; };
  };
  installation = structure "persistence installation" {
    probe = structure.field type.text { };
    creation = structure.field type.text { };
    mount = structure.field (type.option type.text) { default = null; };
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
  interface = structure "persistence interface" {
    installation = structure.field (type.option installation) {
      default = null;
    };
    directories = structure.field (type.list type.text) { default = [ ]; };
  };
  settings = structure "persistence" {
    location = structure.field location { cost = cost.reboot; };
    directories = structure.field (type.list persisted_directory) {
      default = [ ];
      cost = cost.reboot;
    };
    files = structure.field (type.list persisted_file) {
      default = [ ];
      cost = cost.reboot;
    };
  };
}
