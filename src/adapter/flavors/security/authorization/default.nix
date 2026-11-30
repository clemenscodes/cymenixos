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
    presence
    structure
    type
    ;
  inherit (core) permission;
  factor_port = ports.flavors.security.authentication.factors;
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.machine_marker ];
  dependencies = {
    factors = type.option (type.collection factor_port);
    login = type.option (type.adapter ports.flavors.session.login);
    privilege_elevation = type.option (
      type.adapter ports.flavors.security.privilege_elevation
    );
  };
  settings = permission.structures.authorization;
  reception.structure = platform.structures.permission.work;
  reception.presence = presence.requirement;
  interface = structure "authorization interface" {
    grants = structure.list_field permission.structures.grant_record;
  };
}
