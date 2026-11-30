{
  core,
  ports,
  ...
}:
let
  inherit (core.module_system) adapter;
  inherit (ports.system.storage) pools;
  keys = {
    pool = pools.key;
    partition = pools.partitions.key;
    volume = pools.partitions.subpool.volumes.key;
  };
in
adapter {
  port = ports.system.storage;
  name = "linux";
  implementation =
    { node, dependencies, ... }:
    {
      interface = { inherit (node) root; };
      errors = core.storage.root_errors {
        inherit (node) root;
        inherit (dependencies) pools subpools;
        inherit keys;
      };
    };
}
