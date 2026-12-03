{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    ports
    presence
    structure
    type
    ;
in
port {
  adapter_cost = cost.reboot;
  presence = presence.option;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    preferences = type.reception ports.preferences;
    login = type.option (type.adapter ports.flavors.session.login);
  };
  reception.structure = cymenixos.services.structures.work.account;
  interface = structure "account services interface" {
    service_directories = structure.field (type.map type.text) {
      default = { };
    };
  };
}
