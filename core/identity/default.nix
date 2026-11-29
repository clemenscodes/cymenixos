{
  module_system,
  authority,
}: let
  inherit (module_system) cost port structure type;
  identity = port {
    name = "identity";
    adapter_cost = cost.activation;
    markers = [authority.machine_marker];
    settings = structure.closed "identity settings" {
      host_name = structure.field type.text {};
    };
  };
in {
  ports = {inherit identity;};
  extension.fields.identity = structure.field (type.option (type.adapter identity)) {default = null;};
}
