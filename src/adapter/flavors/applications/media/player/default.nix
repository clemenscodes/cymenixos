{
  core,
  platform,
  ports,
  ...
}:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  inherit (core.appearance.structures) exception;
  inherit (ports.flavors.appearance) theme;
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter theme);
  };
  settings = structure "player" {
    appearance = field exception { default = { }; };
  };
  interface = platform.structures.applications.application;
}
