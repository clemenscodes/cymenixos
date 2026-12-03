{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cost
    port
    presence
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (cymenixos.process.structures) invocation;
  time = structure "task time" {
    hour = field (type.option type.integer) { default = null; };
    minute = field type.integer { default = 0; };
    delay_bound_seconds = field type.integer { default = 0; };
  };
  task = structure "task" {
    name = field type.text { };
    invocation = field invocation { };
    time = field time { default = { }; };
  };
in
port {
  adapter_cost = cost.activation;
  presence = presence.option;
  markers = [ authority.machine_marker ];
  settings = structure "task scheduler" {
    tasks = list_field task;
  };
  reception.structure = structure "task scheduler work" {
    tasks = list_field task;
  };
}
