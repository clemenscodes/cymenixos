{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    presence
    structure
    type
    ;
  inherit (structure) field;
  repetitions = type.enumeration [
    "single_login"
    "repeated_login"
  ];
  login_session = structure "automatic login session" {
    desktop_entry = field type.text { };
    command = field type.text { };
  };
  automatic_login = structure "automatic login" {
    account = field type.text { };
    session = field login_session { };
    repetition = field repetitions { default = "single_login"; };
  };
in
port {
  adapter_cost = cost.activation;
  presence = presence.option;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "manager" {
    automatic_login = field (type.option automatic_login) { default = null; };
  };
}
