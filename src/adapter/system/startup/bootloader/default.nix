{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    presence
    structure
    type
    ;
  inherit (structure) field;
  menu_settings = structure "bootloader menu" {
    timeout = field type.integer { default = 5; };
  };
  file_settings = structure "bootloader files" {
    directory = field type.text { default = "/boot/cymenixos"; };
    mount_point = field type.text { default = "/"; };
  };
  menu_interface = structure "bootloader menu interface" {
    path = field type.text { };
    header = field type.text { };
    entry_template = field type.text { };
  };
  file_interface = structure "bootloader files interface" {
    directory = field type.text { };
    mount_point = field type.text { };
  };
in
port {
  adapter_cost = cost.migration;
  presence = presence.requirement;
  markers = [ core.authority.machine_marker ];
  reception.structure = core.startup.structures.work.boot;
  settings = structure "bootloader" {
    menu = field menu_settings { default = { }; };
    files = field file_settings { default = { }; };
  };
  interface = structure "bootloader interface" {
    menu = field menu_interface { };
    files = field file_interface { };
    installation = field (type.option type.text) { default = null; };
  };
}
