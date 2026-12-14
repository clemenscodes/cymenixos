{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    process
    structure
    type
    ;
  share_options = "trans=virtio,version=9p2000.L,ro,msize=1048576,cache=loose";
  share_invocation =
    tag: directory:
    process.invocation "${packages.util-linux}/bin/mount" [
      "--mkdir"
      "--types"
      "9p"
      "--options"
      share_options
      tag
      directory
    ];
  layers = cymenixos.linux.share_layers { inherit cymenixos; } {
    modules = [
      "9p"
      "9pnet_virtio"
    ];
    inherit share_invocation;
  };
in
adapter {
  port = ports.system.storage.shares;
  name = "nine_p";
  kernel_interfaces = [ "linux" ];
  realizations = [ "early" ];
  settings = structure "nine_p" {
    memory_writes = structure.field type.boolean { default = false; };
  };
  implementation =
    { node, settings, ... }:
    {
      interface.realization.early = [ (layers.work settings.memory_writes node) ];
    };
}
