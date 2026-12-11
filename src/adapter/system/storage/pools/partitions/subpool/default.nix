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
  inherit (ports.system.storage) pools;
  inherit (cymenixos.storage.structures) block_device;
  writer = structure "subpool writer" {
    program = structure.field type.text { };
    overhead = structure.field type.integer { };
  };
  volume_installation = structure "volume installation" {
    probe = structure.field (type.option type.text) { default = null; };
    creation = structure.field (type.option type.text) { default = null; };
    growth = structure.field (type.option type.text) { default = null; };
  };
  installation = structure "subpool installation" {
    probe = structure.field type.text { };
    creation = structure.field type.text { };
    opening = structure.field type.text { };
    closing = structure.field type.text { };
    growth = structure.field (type.option type.text) { default = null; };
    free_space = structure.field (type.option type.text) { default = null; };
    volumes = structure.field (type.map volume_installation) { default = { }; };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.installation;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    pool = type.adapter pools;
    partitions = type.collection pools.partitions;
    volumes = type.collection pools.partitions.subpool.volumes;
    enclosing = type.enclosing pools.partitions.subpool;
  };
  settings = structure "subpool" {
    name = structure.field type.text { cost = cost.installation; };
  };
  interface = structure "subpool interface" {
    devices = structure.field (type.map block_device) { };
    volume_settings =
      structure.field (type.map pools.partitions.subpool.volumes.settings)
        {
          default = { };
        };
    volume_kind = structure.field (type.enumeration [
      "block_device"
      "dataset"
    ]) { };
    compatibility = structure.field (type.option type.text) { default = null; };
    label = structure.field (type.option type.text) { default = null; };
    writer = structure.field (type.option writer) { default = null; };
    installation = structure.field (type.option installation) {
      default = null;
    };
  };
}
