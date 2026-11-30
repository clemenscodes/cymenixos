{ core, ports, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (ports.flavors) appearance;
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    monospace_font = type.option (type.adapter appearance.fonts.monospace);
    mail_synchronization = type.option (
      type.adapter ports.flavors.applications.mail.synchronization
    );
  };
  settings = structure "panel" {
    appearance = structure.field core.appearance.structures.exception {
      default = { };
    };
  };
}
