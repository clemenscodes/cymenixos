{
  core,
  ports,
  ...
}:
let
  inherit (core.module_system)
    cost
    port
    type
    ;
  inherit (ports.flavors.appearance) fonts;
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  dependencies = {
    text = type.option (type.adapter fonts.text);
    monospace = type.option (type.adapter fonts.monospace);
    symbols = type.option (type.adapter fonts.symbols);
  };
}
