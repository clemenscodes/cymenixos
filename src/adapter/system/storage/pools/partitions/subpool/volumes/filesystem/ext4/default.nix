{
  core,
  ports,
  packages,
  platform,
  ...
}:
core.storage.file_system_adapter.volume {
  port = ports.system.storage.pools.partitions.subpool.volumes.filesystem;
  storage = ports.system.storage;
  name = "ext4";
  declaration =
    (platform.file_system_declarations { inherit core ports packages; }).ext4;
}
