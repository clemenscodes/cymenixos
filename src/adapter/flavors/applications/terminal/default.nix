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
  inherit (ports.flavors) appearance;
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    font = type.option (type.adapter appearance.fonts.monospace);
  };
  settings = structure "terminal" {
    appearance = structure.field exception { default = { }; };
  };
  interface = platform.structures.applications.application;
}
