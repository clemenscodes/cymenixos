{ core, ports, ... }:
let
  inherit (core.module_system)
    cost
    port
    presence
    type
    ;
in
port {
  adapter_cost = cost.reboot;
  presence = presence.option;
  markers = [ core.authority.machine_marker ];
  dependencies = {
    preferences = type.reception ports.preferences;
    login = type.option (type.adapter ports.flavors.session.login);
  };
  reception.structure = core.services.structures.work.account;
}
