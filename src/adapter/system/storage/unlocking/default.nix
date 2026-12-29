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
  inherit (cymenixos.storage.structures) block_device;
  inherit (cymenixos.startup.structures) early_kernel;
  early_opening = structure "unlocking early opening" {
    text = structure.field type.text { };
    programs = structure.list_field type.text;
    kernel = structure.field early_kernel { default = { }; };
  };
  writer = structure "unlocking writer" {
    program = structure.field type.text { };
    overhead = structure.field type.integer { };
    key_source = structure.field (type.option type.text) { default = null; };
  };
  enrollment_sealing = structure "unlocking enrollment sealing" {
    salt = structure.field type.text { };
  };
  enrollment_card = structure "unlocking enrollment card" {
    relying_party = structure.field type.text { };
    salt = structure.field type.text { };
    card_fingerprints = structure.field (type.map type.text) { default = { }; };
    sealing = structure.field (type.option enrollment_sealing) { default = null; };
  };
  enrollment_passphrase = structure "unlocking enrollment passphrase" {
    source = structure.field type.text { };
    name = structure.field type.text { };
    decryption = structure.field type.text { };
  };
  enrollment_firmware = structure "unlocking enrollment firmware" {
    source = structure.field type.text { };
    measurement = structure.field type.text { };
  };
  enrollment = structure "unlocking enrollment" {
    cards = structure.field (type.list enrollment_card) { };
    passphrase = structure.field (type.option enrollment_passphrase) {
      default = null;
    };
    firmware = structure.field (type.option enrollment_firmware) {
      default = null;
    };
    addition = structure.field type.text { };
    removal = structure.field type.text { };
  };
  installation = structure "unlocking installation" {
    probe = structure.field type.text { };
    creation = structure.field type.text { };
    opening = structure.field type.text { };
    closing = structure.field type.text { };
    growth = structure.field (type.option type.text) { default = null; };
    migration = structure.field (type.option type.text) { default = null; };
    key_source = structure.field (type.option type.text) { default = null; };
    enrollment = structure.field (type.option enrollment) { default = null; };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.installation;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    factors = type.map (type.adapter ports.system.storage.unlocking.factors);
  };
  settings = structure "unlocking" {
    policy = structure.field cymenixos.authentication.policy {
      cost = cost.reboot;
    };
    recovery = structure.field (type.option cymenixos.authentication.policy) {
      default = null;
      cost = cost.reboot;
    };
  };
  interface = structure "unlocking interface" {
    devices = structure.field (type.map (type.list block_device)) { };
    pipe = structure.field (type.option type.text) { default = null; };
    writer = structure.field (type.option writer) { default = null; };
    installation = structure.field (type.option installation) {
      default = null;
    };
    early_opening = structure.field (type.option early_opening) {
      default = null;
    };
  };
}
