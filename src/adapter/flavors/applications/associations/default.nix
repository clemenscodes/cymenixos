{ core, ports, ... }:
let
  inherit (builtins) attrNames filter match;
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports.flavors) applications;
  inherit (applications)
    browsers
    documents
    files
    images
    media
    text
    ;
  inherit (applications.development.version_control) clients;
  chat_clients = applications.chat.clients;
  collection = role_port: type.option (type.collection role_port);
  entries = role_port: type.map (type.adapter role_port);
  dependencies = {
    browsers = collection browsers;
    "browsers.(browser)" = entries browsers;
    "chat.clients" = collection chat_clients;
    "chat.clients.(client)" = entries chat_clients;
    "development.version_control.clients" = collection clients;
    "development.version_control.clients.(client)" = entries clients;
    "documents.office" = type.option (type.adapter documents.office);
    "documents.viewer" = type.option (type.adapter documents.viewer);
    "files.manager" = type.option (type.adapter files.manager);
    "images.editor" = type.option (type.adapter images.editor);
    "images.viewer" = type.option (type.adapter images.viewer);
    "media.player" = type.option (type.adapter media.player);
    package_manager = type.option (type.adapter applications.package_manager);
    terminal = type.option (type.adapter applications.terminal);
    "text.editors" = collection text.editors;
    "text.editors.(editor)" = entries text.editors;
    "text.viewer" = type.option (type.adapter text.viewer);
  };
  role_presence = name: match ".*\\(.*" name == null;
  role_names = filter role_presence (attrNames dependencies);
  defaults = type.map (type.enumeration role_names);
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  inherit dependencies;
  settings = structure "associations" {
    defaults = field defaults { default = { }; };
  };
}
