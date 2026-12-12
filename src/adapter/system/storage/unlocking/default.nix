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
  writer = structure "unlocking writer" {
    program = structure.field type.text { };
    overhead = structure.field type.integer { };
    key_source = structure.field (type.option type.text) { default = null; };
  };
  enrollment_card = structure "unlocking enrollment card" {
    relying_party = structure.field type.text { };
    salt = structure.field type.text { };
    card_fingerprints = structure.field (type.map type.text) { default = { }; };
  };
  enrollment = structure "unlocking enrollment" {
    cards = structure.field (type.list enrollment_card) { };
    passphrase_source = structure.field (type.option type.text) { default = null; };
    firmware_source = structure.field (type.option type.text) { default = null; };
    addition = structure.field type.text { };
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
  reception = {
    structure = structure "unlocking work" {
      places =
        structure.field (type.list cymenixos.storage.structures.encrypted_place)
          {
            default = [ ];
          };
    };
    presence = cymenixos.presence.requirement;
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
  };
}
