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
  inherit (cymenixos.appearance.structures) exception;
  inherit (ports.flavors.applications.files) directories;
  default_shortcuts = {
    D = "downloads";
    I = "pictures";
    M = "music";
    S = "screenshots";
    V = "videos";
    docs = "documents";
    isos = "disk_images";
    ne = "machine_configuration";
    notes = "notes";
    rr = "sources";
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter ports.flavors.appearance.theme);
    directories = type.option (type.adapter directories);
  };
  settings = structure "manager" {
    appearance = structure.field exception { default = { }; };
    shortcuts = structure.field (type.map type.text) {
      default = default_shortcuts;
    };
  };
  inherit (cymenixos.linux.structures.applications) interface;
}
