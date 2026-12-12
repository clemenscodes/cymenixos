{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  inherit (cymenixos.process.structures) duration;
  password_hash = structure "password hash" {
    algorithm = field (type.enumeration [
      "yescrypt"
      "gost_yescrypt"
      "blowfish"
      "sha512"
      "sha256"
    ]) { default = "yescrypt"; };
  };
  quality_bound = structure "password quality bound" {
    minimum = field (type.option type.integer) { default = null; };
  };
  quality = structure "password quality" {
    length = field quality_bound { default = { }; };
    classes = field quality_bound { default = { }; };
  };
  password = structure "stack password" {
    hash = field password_hash { default = { }; };
    quality = field (type.option quality) { default = null; };
    emptiness = field (type.enumeration [
      "refusal"
      "acceptance"
    ]) { default = "refusal"; };
  };
  failure = structure "stack failure" {
    delay = field (type.option duration) { default = null; };
  };
  lockout = structure "stack lockout" {
    attempts = field type.integer { };
    interval = field duration { };
    duration = field duration { };
  };
  identifier = structure "account identifier" {
    minimum = field type.integer { default = 1000; };
  };
  ordinary_account = structure "ordinary account" {
    identifier = field identifier { default = { }; };
  };
in
port {
  adapters = cardinality.required;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "stack" {
    password = field password { default = { }; };
    failure = field failure { default = { }; };
    lockout = field (type.option lockout) { default = null; };
    ordinary_account = field ordinary_account { default = { }; };
  };
  reception.structure = cymenixos.linux.structures.security.authentication.work;
}
