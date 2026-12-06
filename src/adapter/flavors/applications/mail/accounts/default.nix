{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  server =
    name: default_port:
    structure name {
      host = field type.text { };
      port = field type.integer { default = default_port; };
    };
  servers = structure "mail servers" {
    submission = field (server "mail submission server" 465) { };
    retrieval = field (server "mail retrieval server" 993) { };
  };
  login = structure "mail login" {
    name = field type.text { };
    password_file = field type.text { };
  };
in
port {
  adapters = cardinality.multiple "account";
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  collection = structure "mail accounts" {
    default_account = field type.entry { };
  };
  settings = structure "mail account" {
    address = field type.text { };
    display_name = field type.text { };
    login = field login { };
    servers = field servers { };
  };
}
