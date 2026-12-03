{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    ports
    presence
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
    ]) { };
  };
in
port {
  adapter_cost = cost.installation;
  presence = presence.requirement;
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
    bootloader = type.adapter ports.system.startup.bootloader;
    hierarchies = type.map (type.adapter ports.flavors.base.hierarchy);
    flavors = type.collection ports.flavors;
  };
  interface = structure "disks interface" {
    writer = field type.derivation { };
    disks = field (type.list disk) { };
    early_archive = field (type.option type.text) { default = null; };
  };
}
