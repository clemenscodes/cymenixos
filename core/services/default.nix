{
  module_system,
  authority,
  process,
}: let
  inherit (module_system) cost port structure type;
  service = structure.closed "service" {
    name = structure.field type.text {};
    invocation = structure.field process.structures.invocation {};
  };
  system_work = structure.closed "system work" {
    services = structure.field (type.list service) {default = [];};
    start_steps = structure.field (type.list process.structures.step) {default = [];};
  };
  service_manager = port {
    name = "services.service_manager";
    adapter_cost = cost.reboot;
    markers = [authority.machine_marker];
    reception = system_work;
    interface = structure.closed "service manager interface" {
      init_program = structure.field type.text {};
    };
  };
  terminal_login = port {
    name = "services.terminal_login";
    adapter_cost = cost.activation;
    markers = [authority.machine_marker];
    settings = structure.closed "terminal login settings" {
      terminals = structure.field (type.list type.text) {default = ["tty1"];};
    };
  };
  device_manager = port {
    name = "services.device_manager";
    adapter_cost = cost.reboot;
    markers = [authority.machine_marker];
  };
  program_service = port {
    name = "services.program_service";
    adapter_cost = cost.activation;
    markers = [authority.machine_marker];
    settings = structure.closed "program service settings" {
      name = structure.field type.text {};
      steps = structure.field (type.list process.structures.step) {default = [];};
      handoff = structure.field process.structures.invocation {};
      rescue = structure.field (type.option process.structures.invocation) {default = null;};
    };
  };
  services = structure.closed "services" {
    service_manager = structure.field (type.adapter service_manager) {};
    terminal_login = structure.field (type.option (type.adapter terminal_login)) {default = null;};
    device_manager = structure.field (type.option (type.adapter device_manager)) {default = null;};
    program_services = structure.field (type.list (type.adapter program_service)) {default = [];};
  };
in {
  ports = {inherit service_manager terminal_login device_manager program_service;};
  structures = {inherit service system_work services;};
  extension.fields.services = structure.field (type.option services) {default = null;};
}
