{
  core,
  ports,
  packages,
  platform,
  ...
}:
core.storage.file_system_adapter.partition {
  port = ports.system.storage.pools.partitions.filesystem;
  unlocking = ports.system.storage.unlocking;
  storage = ports.system.storage;
  name = "ext4";
  declaration =
    (platform.file_system_declarations { inherit core ports packages; }).ext4;
}
