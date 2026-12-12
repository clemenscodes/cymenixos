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
  inherit (ports.flavors.applications.files) directories;
  library = structure "music library" {
    directory = field type.text { };
  };
  visualizer = structure "music visualizer" {
    pipe = field type.text { };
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
    directories = type.adapter directories;
    audio = type.option (type.adapter ports.flavors.audio.server);
    discovery = type.option (type.adapter ports.flavors.network.names.discovery);
  };
  interface = structure "music server interface" {
    library = field library { };
    socket = field type.text { };
    visualizer = field (type.option visualizer) { default = null; };
    default = field type.boolean { default = false; };
  };
}
