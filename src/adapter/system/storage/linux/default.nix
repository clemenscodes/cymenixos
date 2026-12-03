{ cymenixos, ... }:
let
  inherit (cymenixos) adapter ports;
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
      errors = cymenixos.storage.root_errors {
        inherit (node) root;
        inherit (dependencies) pools subpools;
        inherit keys;
      };
    };
}
