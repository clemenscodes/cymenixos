{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field option_field;
  inherit (cymenixos.process.structures) duration;
  refresh = structure "firmware catalog refresh" {
    hour = option_field type.integer;
    minute = field type.integer { default = 0; };
    delay_bound = field duration { default.milliseconds = 3600000; };
  };
  catalog = structure "firmware catalog" {
    testing_release = field type.boolean { default = false; };
    refresh = field refresh { default = { }; };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "firmware updates" {
    catalog = field catalog { default = { }; };
  };
}
