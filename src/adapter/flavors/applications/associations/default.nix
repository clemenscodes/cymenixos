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
  inherit (ports.flavors) applications;
  inherit (applications)
    browsers
    chat
    development
    documents
    files
    images
    media
    text
    ;
  role = role_port: type.option (type.adapter role_port);
  entry_role = role_port: {
    collection = type.option (type.collection role_port);
    entries = type.map (type.adapter role_port);
  };
  dependencies = {
    browsers = entry_role browsers;
    chat.clients = entry_role chat.clients;
    development.version_control.clients = entry_role development.version_control.clients;
    documents = {
      office = role documents.office;
      viewer = role documents.viewer;
    };
    files.manager = role files.manager;
    images = {
      editor = role images.editor;
      viewer = role images.viewer;
    };
    media.player = role media.player;
    package_manager = role applications.package_manager;
    terminal = role applications.terminal;
    text = {
      editors = entry_role text.editors;
      viewer = role text.viewer;
    };
  };
  role_name = stated_role: stated_role.name;
  role_names = map role_name (cymenixos.applications.roles dependencies);
  defaults = type.map (type.enumeration role_names);
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  inherit dependencies;
  settings = structure "associations" {
    defaults = field defaults { default = { }; };
  };
}
