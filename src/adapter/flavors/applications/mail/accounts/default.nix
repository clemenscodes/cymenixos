{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field option_field;
  encryptions = type.enumeration [
    "implicit_tls"
    "starttls"
  ];
  mechanisms = type.enumeration [
    "login"
    "plain"
  ];
  authentication = structure "mail server authentication" {
    mechanism = option_field mechanisms;
  };
  server =
    name: default_port:
    structure name {
      host = field type.text { };
      port = field type.integer { default = default_port; };
      encryption = field encryptions { default = "implicit_tls"; };
      authentication = field authentication { default = { }; };
    };
  servers = structure "mail servers" {
    submission = field (server "mail submission server" 465) { };
    retrieval = field (server "mail retrieval server" 993) { };
  };
  login = structure "mail login" {
    name = field type.text { };
    password = field cymenixos.secrets.structures.secret { };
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
