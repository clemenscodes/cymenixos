{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    ports
    structure
    type
    ;
  inherit (ports.flavors) appearance;
in
port {
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    icons = type.option (type.adapter appearance.icons);
    fonts.monospace = type.option (type.adapter appearance.fonts.monospace);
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
