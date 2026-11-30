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
in
port {
  adapter_cost = cost.activation;
  presence = presence.requirement;
  markers = [ core.authority.machine_marker ];
  dependencies = {
    kernel = type.adapter ports.flavors.startup.kernel;
    initramfs = type.adapter ports.flavors.startup.initramfs;
    init = type.adapter ports.flavors.startup.init;
    userland = type.adapter ports.flavors.base.userland;
    bootloader = type.option (type.adapter ports.system.startup.bootloader);
  };
  reception.structure = platform.structures.generation.activation_work;
  settings = structure "hierarchy" {
    programs = structure.list_field type.derivation;
    configuration_files =
      structure.field (type.list platform.structures.generation.configuration_file)
        { default = [ ]; };
  };
  interface = structure "hierarchy interface" {
    entries =
      structure.field (type.list core.generation.structures.generation_entry)
        { };
    kernel = structure.field type.text { };
    initramfs = structure.field type.text { };
    parameters = structure.field (type.list type.text) { };
  };
}
