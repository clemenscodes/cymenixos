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
  location = structure "persistence location" {
    pool = structure.field type.text { };
    partition = structure.field type.text { };
    volume = structure.field (type.option type.text) { default = null; };
    subvolume = structure.field (type.option type.text) { default = null; };
  };
  persisted_directory = structure "persisted directory" {
    path = structure.field type.text { };
    mode = structure.field type.text { default = "0755"; };
    owner = structure.field (type.option type.text) { default = null; };
  };
  installation = structure "persistence installation" {
    probe = structure.field type.text { };
    creation = structure.field type.text { };
    mount = structure.field (type.option type.text) { default = null; };
  };
  file_directory = structure "persisted file directory" {
    mode = structure.field type.text { default = "0755"; };
  };
  persisted_file = structure "persisted file" {
    path = structure.field type.text { };
    directory = structure.field file_directory { default.mode = "0755"; };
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
    preferences = type.reception ports.preferences;
  };
  reception.structure = structure "persistence work" {
    directories = structure.field (type.list persisted_directory) {
      default = [ ];
    };
    files = structure.field (type.list persisted_file) { default = [ ]; };
  };
  interface = structure "persistence interface" {
    installation = structure.field (type.option installation) {
      default = null;
    };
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
