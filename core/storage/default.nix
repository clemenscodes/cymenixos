{
  module_system,
  authority,
}: let
  inherit (module_system) cost port structure type;
  file_system = port {
    name = "storage.file_system";
    adapter_cost = cost.installation;
    markers = [authority.machine_marker];
    settings = structure.closed "file system settings" {
      mount_point = structure.field type.text {cost = cost.reboot;};
      label = structure.field type.text {cost = cost.installation;};
    };
  };
  storage = structure.closed "storage" {
    root = structure.field (type.adapter file_system) {};
  };
in {
  ports = {inherit file_system;};
  structures = {inherit storage;};
  extension.fields.storage = structure.field (type.option storage) {default = null;};
}
