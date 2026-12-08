{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    process
    structure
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
  receivers = [ ports.flavors.startup.initramfs ];
  settings = structure "nine_p" {
    writes = structure.field layers.write_modes { default = "refusal"; };
  };
  implementation =
    { node, settings, ... }:
    {
      contributions = [
        (contribution ports.flavors.startup.initramfs (
          layers.works.${settings.writes} node
        ))
      ];
    };
}
