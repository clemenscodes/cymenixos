{ core, ports, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports.flavors.appearance) theme;
  inherit (ports.flavors.applications.mail) accounts;
in
port {
  adapter_cost = cost.activation;
  entry = "client";
  markers = [ core.authority.account_marker ];
  dependencies = {
    accounts = type.collection accounts;
    theme = type.option (type.adapter theme);
  };
  settings = structure "mail client" {
    appearance = field core.appearance.structures.exception { default = { }; };
  };
}
