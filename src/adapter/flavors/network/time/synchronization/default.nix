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
    burst = field type.boolean { default = true; };
    authentication =
      field (type.option (type.enumeration [ "network_time_security" ]))
        {
          default = null;
        };
  };
  clock_correction = structure "synchronization clock correction" {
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
    burst = true;
    authentication = null;
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "synchronization" {
    servers = field (type.list server) { default = [ pool_server ]; };
    clock_correction = field (type.option clock_correction) { default = { }; };
    hardware_clock = field hardware_clock { default = { }; };
    clients = field clients { default = { }; };
  };
}
