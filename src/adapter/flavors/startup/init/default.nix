{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    generation
    port
    structure
    type
    ;
  inherit (structure) field;
  inherit (cymenixos.process.structures) duration retry;
  restart_settings = structure "service restart" {
    delay = field (type.option duration) { default = null; };
  };
  readiness_settings = structure "service readiness" {
    retry = field (type.option retry) {
      default = {
        interval.milliseconds = 100;
        time_bound.milliseconds = 10000;
      };
    };
  };
  service_settings = structure "init services" {
    restart = field restart_settings { default = { }; };
    readiness = field readiness_settings { default = { }; };
  };
  termination_settings = structure "process termination" {
    delay = field duration { default.milliseconds = 2000; };
  };
  shutdown_settings = structure "init shutdown" {
    termination = field termination_settings { default = { }; };
  };
in
port {
  adapters = cardinality.required;
  adapter_cost = cost.reboot;
  markers = [ authority.machine_marker ];
  settings = structure "init" {
    services = field service_settings { default = { }; };
    shutdown = field shutdown_settings { default = { }; };
  };
  interface = structure "init interface" {
    program = structure.field type.text { };
    kernel_restart_probe = structure.option_field type.text;
    generation_entries =
      structure.field (type.list generation.structures.generation_entry)
        { };
  };
}
