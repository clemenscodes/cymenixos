{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  actions = structure "login actions" {
    lock = field type.text { };
    suspension = field type.text { };
    shutdown = field type.text { };
    restart = field type.text { };
  };
  presence = structure "login presence" {
    device_marker = field type.text { };
  };
  runtime_directory_states = type.enumeration [
    "creation"
    "omission"
  ];
in
port {
  adapter_cost = cost.reboot;
  markers = [ core.authority.machine_marker ];
  settings = structure "login" {
    terminals = field (type.list type.text) { default = [ "tty1" ]; };
  };
  interface = structure "login interface" {
    actions = field (type.option actions) { default = null; };
    presence = field (type.option presence) { default = null; };
    runtime_directories = field runtime_directory_states {
      default = "omission";
    };
  };
}
