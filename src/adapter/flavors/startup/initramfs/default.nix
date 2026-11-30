{
  core,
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
  inherit (structure) field list_field;
  module_settings = structure "initramfs modules" {
    start = list_field type.text;
    demand = list_field type.text;
  };
in
port {
  adapter_cost = cost.reboot;
  presence = presence.requirement;
  markers = [ core.authority.machine_marker ];
  dependencies = {
    kernel = type.adapter ports.flavors.startup.kernel;
  };
  reception.structure = core.startup.structures.work.early;
  settings = structure "initramfs" {
    modules = field module_settings { default = { }; };
  };
  interface = structure "initramfs interface" {
    image = field type.text { };
  };
}
