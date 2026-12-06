{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    generation
    port
    ports
    structure
    type
    ;
in
port {
  adapters = cardinality.required;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  dependencies = {
    kernel = type.adapter ports.flavors.startup.kernel;
    initramfs = type.adapter ports.flavors.startup.initramfs;
    init = type.adapter ports.flavors.startup.init;
    userland = type.adapter ports.flavors.base.userland;
    bootloader = type.option (type.adapter ports.system.startup.bootloader);
  };
  reception.structure = cymenixos.linux.structures.generation.activation_work;
  settings = structure "hierarchy" {
    programs = structure.list_field type.derivation;
    configuration_files =
      structure.field
        (type.list cymenixos.linux.structures.generation.configuration_file)
        { default = [ ]; };
  };
  interface = structure "hierarchy interface" {
    entries =
      structure.field (type.list generation.structures.generation_entry)
        { };
    kernel = structure.field type.text { };
    initramfs = structure.field type.text { };
    parameters = structure.field (type.list type.text) { };
  };
}
