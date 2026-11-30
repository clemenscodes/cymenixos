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
  inherit (ports.flavors.applications.development) version_control;
in
port {
  entry = "client";
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  collection = structure "clients" {
    default_client = field (type.option type.entry) { default = null; };
  };
  dependencies = {
    version_control = type.adapter version_control;
    theme = type.option (type.adapter ports.flavors.appearance.theme);
  };
  settings = structure "client" {
    appearance = field core.appearance.structures.exception { default = { }; };
  };
  interface = platform.structures.applications.application;
}
