{
  core,
  ports,
  platform,
  ...
}:
let
  inherit (core.module_system) cost port type;
  inherit (ports.flavors.applications.files) directories;
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  interface = platform.structures.applications.application;
  dependencies.directories = type.adapter directories;
}
