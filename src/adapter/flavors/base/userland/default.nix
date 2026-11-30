{ core, platform, ... }:
let
  inherit (core.module_system)
    cost
    port
    presence
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (core.process.structures) invocation;
  inherit (platform.structures.generation) privileged_program;
  shell = structure "userland shell" {
    program = field type.text { };
    login_paths = list_field type.text;
    refusal = field type.text { };
  };
  commands = structure "userland commands" {
    memory_mount = field invocation { };
    directory_creation = field invocation { };
    marker = field invocation { };
  };
in
port {
  adapter_cost = cost.activation;
  presence = presence.requirement;
  markers = [ core.authority.machine_marker ];
  interface = structure "userland interface" {
    shell = field shell { };
    packages = list_field type.derivation;
    privileged_programs = list_field privileged_program;
    commands = field commands { };
  };
}
