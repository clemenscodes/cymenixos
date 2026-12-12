{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    linux
    port
    structure
    type
    ;
  inherit (structure) field;
  account = structure "account" (
    linux.structures.login.login.fields
    // {
      identifier = field (type.option type.integer) { default = null; };
    }
  );
in
port {
  adapters = cardinality.required;
  adapter_cost = cost.migration;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "users" {
    accounts = field (type.map account) { default = { }; };
  };
  interface = structure "users interface" {
    accounts = field (type.list type.text) { default = [ ]; };
  };
}
