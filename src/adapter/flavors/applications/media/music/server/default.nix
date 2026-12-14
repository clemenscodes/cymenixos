{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ports
    structure
    type
    ;
  inherit (structure) field;
  library = structure "music library" {
    directory = field type.text { };
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  settings = structure "servers" {
    default_server = field (type.option type.selection) { default = null; };
  };
  dependencies = {
    audio = type.option (type.adapter ports.flavors.audio.server);
    discovery = type.option (type.adapter ports.flavors.network.names.discovery);
  };
  interface = structure "music server interface" {
    library = field library { };
    socket = field type.text { };
    default_selection = field type.boolean { default = false; };
  };
}
