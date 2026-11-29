{
  module_system,
  authority,
  process,
  startup,
  services,
}: let
  inherit (module_system) cost port structure type;
  configuration_file = structure.closed "configuration file" {
    path = structure.field type.text {};
    source = structure.field type.text {};
  };
  activation_work = structure.closed "activation work" {
    configuration_files = structure.field (type.list configuration_file) {default = [];};
    steps = structure.field (type.list process.structures.step) {default = [];};
    transition_steps = structure.field (type.list process.structures.step) {default = [];};
  };
  generation = port {
    name = "generation";
    adapter_cost = cost.activation;
    markers = [authority.machine_marker];
    dependencies = {
      kernel = type.adapter startup.ports.kernel;
      initramfs = type.adapter startup.ports.initramfs;
      service_manager = type.adapter services.ports.service_manager;
      bootloader = type.option (type.adapter startup.ports.bootloader);
    };
    reception = activation_work;
    interface = structure.closed "generation interface" {
      path = structure.field type.text {};
      kernel = structure.field type.text {};
      initramfs = structure.field type.text {};
      parameters = structure.field (type.list type.text) {};
    };
  };
in {
  ports = {inherit generation;};
  structures = {inherit configuration_file activation_work;};
  extension.fields.generation = structure.field (type.option (type.adapter generation)) {default = null;};
}
