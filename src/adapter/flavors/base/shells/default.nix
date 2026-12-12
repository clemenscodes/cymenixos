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
  inherit (structure) field list_field option_field;
  prompt_exception = structure "shell prompt exception" {
    presence = option_field cymenixos.appearance.presences;
  };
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
    prompt = field prompt_exception { default = { }; };
  };
}
