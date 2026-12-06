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
  inherit (ports.flavors) appearance;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    icons = type.option (type.adapter appearance.icons);
    fonts.monospace = type.option (type.adapter appearance.fonts.monospace);
    login = type.option (type.adapter ports.flavors.session.login);
    mail_synchronization = type.option (
      type.adapter ports.flavors.applications.mail.synchronization
    );
  };
  settings = structure "panel" {
    appearance = structure.field cymenixos.appearance.structures.exception {
      default = { };
    };
  };
  interface = structure "panel interface" {
    notification_service = structure.field (type.enumeration [
      "presence"
      "absence"
    ]) { };
  };
}
