{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    ports
    services
    structure
    type
    ;
  inherit (structure) field;
  inherit (cymenixos.process.structures) duration retry;
  restart_settings = structure "service restart" {
    delay = field (type.option duration) { default = null; };
  };
  readiness_settings = structure "service readiness" {
    retry = field (type.option retry) { default = null; };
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
  dependencies.logging = type.option (type.adapter ports.flavors.base.logging);
  reception.structure = services.structures.work.system;
  settings = structure "init" {
    services = field service_settings { default = { }; };
    shutdown = field shutdown_settings { default = { }; };
  };
  interface = structure "init interface" {
    program = structure.field type.text { };
  };
}
