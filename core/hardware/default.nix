{
  module_system,
  authority,
}: let
  inherit (module_system) cost port structure type;
  model = port {
    name = "hardware.model";
    adapter_cost = cost.reboot;
    markers = [authority.machine_marker];
  };
  hardware = structure.closed "hardware" {
    firmware = structure.field (type.enumeration ["bios" "uefi" "libreboot" "raspberry_pi" "host"]) {};
    model = structure.field (type.option (type.adapter model)) {default = null;};
  };
in {
  ports = {inherit model;};
  structures = {inherit hardware;};
  extension.fields.hardware = structure.field (type.option hardware) {default = null;};
}
