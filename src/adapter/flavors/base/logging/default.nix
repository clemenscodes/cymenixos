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
  inherit (cymenixos.process.structures) invocation;
  size_settings = structure "log size" {
    bytes = field type.integer { };
  };
  rotation_settings = structure "log rotation" {
    size = field (type.option size_settings) { default = null; };
    count = field (type.option type.integer) { default = null; };
  };
in
port {
  adapters = cardinality.required;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "logging" {
    directory = field type.text { default = "/var/log"; };
    rotation = field rotation_settings { default = { }; };
  };
  interface = structure "logging interface" {
    recorder = structure.field invocation { };
    directory = structure.field type.text { };
  };
}
