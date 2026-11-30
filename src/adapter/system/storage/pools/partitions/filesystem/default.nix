{
  core,
  ports,
  ...
}:
let
  inherit (core.module_system) cost port type;
in
port {
  adapter_cost = cost.installation;
  markers = [ core.authority.machine_marker ];
  dependencies = {
    pool = type.adapter ports.system.storage.pools;
    partitions = type.collection ports.system.storage.pools.partitions;
    unlocking = type.option (type.adapter ports.system.storage.unlocking);
    storage = type.adapter ports.system.storage;
  };
  settings = core.storage.structures.file_system.settings;
  interface = core.storage.structures.file_system.interface;
}
