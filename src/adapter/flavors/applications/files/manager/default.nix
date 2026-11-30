{
  core,
  ports,
  platform,
  ...
}:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (core.appearance.structures) exception;
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "manager" {
    appearance = structure.field exception { default = { }; };
  };
  interface = platform.structures.applications.application;
}
