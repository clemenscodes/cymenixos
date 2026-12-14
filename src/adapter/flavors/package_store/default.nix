{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field list_field option_field;
  inherit (cymenixos.process.structures) duration;
  sandbox_modes = type.enumeration [
    "isolation"
    "relaxation"
  ];
  build_machine = structure "build machine" {
    address = field type.text { };
    systems = list_field type.text;
    key = option_field type.text;
    jobs = option_field type.integer;
    features = list_field type.text;
  };
  build = structure "package store build" {
    cores = field type.integer { default = 0; };
    jobs = option_field type.integer;
    sandbox = field (type.option sandbox_modes) { default = "isolation"; };
    machines = list_field build_machine;
  };
  collection_time = structure "collection time" {
    hour = field type.integer { };
    minute = field type.integer { default = 0; };
  };
  collection = structure "package store collection" {
    time = field collection_time { };
    age = option_field duration;
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "package store" {
    caches = list_field type.text;
    public_keys = list_field type.text;
    signatures = field type.boolean { default = true; };
    build = field build { default = { }; };
    collection = option_field collection;
  };
}
