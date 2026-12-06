{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (cymenixos.process.structures) invocation;
  inherit (cymenixos.linux.structures.generation) privileged_program;
  login = structure "userland login" {
    default_path = field type.text { };
    paths = list_field type.text;
  };
  shell = structure "userland shell" {
    program = field type.text { };
    login = field login { };
    refusal = field type.text { };
  };
  commands = structure "userland commands" {
    memory_mount = field invocation { };
    directory_creation = field invocation { };
    marker = field invocation { };
  };
in
port {
  adapters = cardinality.required;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  interface = structure "userland interface" {
    shell = field shell { };
    packages = list_field type.derivation;
    privileged_programs = list_field privileged_program;
    commands = field commands { };
  };
}
