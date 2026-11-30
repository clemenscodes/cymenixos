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
  inherit (ports.flavors.appearance) theme;
in
port {
  adapter_cost = cost.activation;
  entry = "browser";
  markers = [ core.authority.account_marker ];
  collection = structure "browsers" {
    default_browser = field (type.option type.entry) { default = null; };
  };
  dependencies = {
    theme = type.option (type.adapter theme);
    region = type.option (type.adapter ports.flavors.region);
  };
  settings = structure "browser" {
    appearance = field core.appearance.structures.exception { default = { }; };
  };
  interface = platform.structures.applications.application;
}
