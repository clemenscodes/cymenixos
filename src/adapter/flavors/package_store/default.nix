{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    error
    port
    structure
    type
    ;
  inherit (structure) field list_field option_field;
  inherit (cymenixos.process.structures) duration;
  signature_policies = type.enumeration [
    "requirement"
    "omission"
  ];
  sandbox_modes = type.enumeration [
    "isolation"
    "relaxation"
    "omission"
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
    sandbox = field sandbox_modes { default = "isolation"; };
    machines = list_field build_machine;
  };
  collection_time = structure "collection time" {
    hour = field type.integer { };
    minute = field type.integer { default = 0; };
  };
  day = 86400000;
  collection_errors =
    { value, path, ... }:
    let
      age = value.age or null;
      milliseconds = if age == null then 0 else age.milliseconds or 0;
      day_remainder = milliseconds - milliseconds / day * day;
      conformity = day_remainder == 0;
      mismatch = error.mismatch.type {
        path = path ++ [ "age" ];
        expectation = "an age in whole days";
        finding = "an age of ${toString milliseconds} milliseconds";
      };
    in
    if conformity then [ ] else [ mismatch ];
  collection = structure.specification (structure "package store collection" {
    time = field collection_time { };
    age = option_field duration;
  }) { errors = collection_errors; };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "package store" {
    substituters = field (type.list type.text) {
      default = [ "https://cache.nixos.org/" ];
    };
    public_keys = field (type.list type.text) {
      default = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      ];
    };
    signatures = field signature_policies { default = "requirement"; };
    build = field build { default = { }; };
    collection = option_field collection;
  };
}
