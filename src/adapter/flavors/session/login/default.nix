{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  inherit (cymenixos.process.structures) duration;
  actions = structure "login actions" {
    lock = field type.text { };
    suspension = field type.text { };
    shutdown = field type.text { };
    restart = field type.text { };
    hibernation = field type.text { };
    logout = field type.text { };
  };
  presence = structure "login presence" {
    device_marker = field type.text { };
    account_program = field type.text { };
  };
  runtime_directory_states = type.enumeration [
    "creation"
    "omission"
  ];
  seat_states = type.enumeration [
    "management"
    "omission"
  ];
  control_action = type.enumeration [
    "inaction"
    "power_off"
    "reboot"
    "halt"
    "suspension"
    "hibernation"
    "hybrid_sleep"
    "suspension_then_hibernation"
    "lock"
  ];
  lid_switch = structure "login lid switch" {
    machine = field control_action { default = "suspension"; };
    dock = field control_action { default = "inaction"; };
  };
  keys = structure "login keys" {
    power = field control_action { default = "power_off"; };
    suspension = field control_action { default = "suspension"; };
    hibernation = field control_action { default = "hibernation"; };
    reboot = field control_action { default = "reboot"; };
  };
  idle = structure "login idle" {
    action = field control_action { default = "inaction"; };
    delay = field duration { default.milliseconds = 1800000; };
  };
  control_actions = structure "login control actions" {
    lid_switch = field lid_switch { default = { }; };
    keys = field keys { default = { }; };
    idle = field idle { default = { }; };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.reboot;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "login" {
    terminals = field (type.list type.text) { default = [ "tty1" ]; };
    actions = field (type.option control_actions) { default = null; };
  };
  interface = structure "login interface" {
    actions = field (type.option actions) { default = null; };
    presence = field (type.option presence) { default = null; };
    runtime_directories = field runtime_directory_states {
      default = "omission";
    };
    seats = field seat_states { default = "omission"; };
  };
}
