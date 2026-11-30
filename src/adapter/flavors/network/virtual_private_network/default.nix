{
  core,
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
  name_resolution = type.option (
    type.adapter ports.flavors.network.names.resolution
  );
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.machine_marker ];
  dependencies = { inherit name_resolution; };
  settings = structure "virtual private network" {
    account_file = structure.field type.text { };
  };
}
