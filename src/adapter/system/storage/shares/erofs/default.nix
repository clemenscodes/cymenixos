{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    process
    storage
    structure
    type
    ;
  share_invocation =
    tag: directory:
    process.invocation "${packages.util-linux}/bin/mount" [
      "--mkdir"
      "--types"
      "erofs"
      "--options"
      "ro"
      "LABEL=${tag}"
      directory
    ];
  layers = cymenixos.linux.share_layers { inherit cymenixos; } {
    modules = [ "erofs" ];
    inherit share_invocation;
    share_settings.retry = storage.device_retry;
  };
in
adapter {
  port = ports.system.storage.shares;
  name = "erofs";
  kernel_interfaces = [ "linux" ];
  realizations = [ "early" ];
  settings = structure "erofs" {
    memory_writes = structure.field type.boolean { default = false; };
  };
  implementation =
    { node, settings, ... }:
    {
      interface.realization.early = [ (layers.work settings.memory_writes node) ];
    };
}
