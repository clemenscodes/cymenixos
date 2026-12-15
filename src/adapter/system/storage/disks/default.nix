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
  inherit (ports.system.storage) pools;
  inherit (pools) partitions;
  disk = structure "disk" {
    role = field type.text { };
    serial = field type.text { };
    file = field type.text { };
    medium = field (type.enumeration [
      "fixed_disk"
      "optical_disc"
      "memory_archive"
    ]) { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.installation;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    storage = type.adapter ports.system.storage;
    disks = type.collection ports.system.hardware.disks;
    pools = type.map (type.adapter pools);
    partition_file_systems = type.map (type.adapter partitions.filesystem);
    volume_file_systems = type.map (
      type.adapter partitions.subpool.volumes.filesystem
    );
    subpools = type.map (type.adapter partitions.subpool);
    unlocking = type.option (type.adapter ports.system.storage.unlocking);
    endpoint = type.option (type.adapter ports.system.storage.unlocking.endpoint);
    swap = type.option (type.adapter ports.system.storage.swap);
    persistence = type.option (type.adapter ports.system.storage.persistence);
    bootloader = type.adapter ports.system.startup.bootloader;
    kernels = type.map (type.adapter ports.flavors.startup.kernel);
    initramfs = type.map (type.adapter ports.flavors.startup.initramfs);
    flavors = type.collection ports.flavors;
  };
  interface = structure "disks interface" {
    writer = field (type.option type.derivation) { default = null; };
    disks = field (type.list disk) { default = [ ]; };
    early_archive = field (type.option type.text) { default = null; };
    storage = field (type.option type.derivation) { default = null; };
  };
}
