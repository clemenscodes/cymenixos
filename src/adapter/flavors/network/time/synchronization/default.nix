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
  inherit (structure) field;
  inherit (cymenixos.process.structures) duration;
  server = structure "synchronization server" {
    name = field type.text { };
    kind = field (type.enumeration [
      "pool"
      "server"
    ]) { default = "pool"; };
    burst = field (type.enumeration [
      "initial"
      "absence"
    ]) { default = "initial"; };
    authentication = field (type.enumeration [
      "absence"
      "network_time_security"
    ]) { default = "absence"; };
  };
  step = structure "synchronization step" {
    threshold = field duration { default.milliseconds = 1000; };
    limit = field type.integer { default = 3; };
  };
  hardware_clock = structure "synchronization hardware clock" {
    synchronization = field type.boolean { default = true; };
  };
  clients = structure "synchronization clients" {
    networks = structure.list_field type.text;
  };
  pool_server = {
    name = "pool.ntp.org";
    kind = "pool";
    burst = "initial";
    authentication = "absence";
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "synchronization" {
    servers = field (type.list server) { default = [ pool_server ]; };
    step = field (type.option step) { default = { }; };
    hardware_clock = field hardware_clock { default = { }; };
    clients = field clients { default = { }; };
  };
}
