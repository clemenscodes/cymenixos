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
  role = role_port: type.map (type.adapter role_port);
  history_scopes = type.enumeration [
    "session"
    "account"
  ];
  history_exclusions = type.enumeration [
    "consecutive_duplicate"
    "space_prefix"
  ];
  history = structure "shell history" {
    size = field (type.option type.integer) { default = null; };
    scope = field history_scopes { default = "session"; };
    exclusions = field (type.list history_exclusions) { default = [ ]; };
  };
  key_maps = type.enumeration [
    "emacs"
    "vi"
  ];
  line_editor = structure "shell line editor" {
    key_map = field (type.option key_maps) { default = null; };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter ports.flavors.appearance.theme);
    applications = {
      terminal = role applications.terminal;
      text.editors = role applications.text.editors;
      files = {
        manager = role applications.files.manager;
        remote_storage = role applications.files.remote_storage;
      };
      development.version_control.clients = role applications.development.version_control.clients;
      package_manager = role applications.package_manager;
    };
    multiplexer = role ports.flavors.session.shell.multiplexer;
  };
  settings = structure "shell" {
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
    history = field history { default = { }; };
    line_editor = field line_editor { default = { }; };
  };
  interface = structure "shell interface" {
    package = field type.derivation { };
  };
}
