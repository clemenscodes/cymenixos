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
    games
    images
    mail
    media
    text
    ;
  role = role_port: type.map (type.adapter role_port);
  dependencies = {
    browsers = role browsers;
    chat.clients = role chat.clients;
    development.version_control.clients = role development.version_control.clients;
    documents = {
      office = role documents.office;
      viewer = role documents.viewer;
    };
    files = {
      manager = role files.manager;
      sharing = role files.sharing;
    };
    games.launchers = role games.launchers;
    images = {
      editor = role images.editor;
      viewer = role images.viewer;
    };
    mail.clients = role mail.clients;
    media.player = role media.player;
    package_manager = role applications.package_manager;
    terminal = role applications.terminal;
    text = {
      editors = role text.editors;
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
