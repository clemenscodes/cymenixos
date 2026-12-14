{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    ports
    structure
    type
    ;
  inherit (structure) field list_field;
in
port {
  adapters = cardinality.multiple "shell";
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  dependencies.prompt = type.option (
    type.adapter ports.flavors.session.shell.prompt
  );
  settings = structure "shell" {
    program_directories = list_field type.text;
    prompt = field type.boolean { default = true; };
  };
}
