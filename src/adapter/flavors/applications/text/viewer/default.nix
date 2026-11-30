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
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "viewer" {
    appearance = structure.field core.appearance.structures.exception {
      default = { };
    };
  };
  interface = platform.structures.applications.application;
}
