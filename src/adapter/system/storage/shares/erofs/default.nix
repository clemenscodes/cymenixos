{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    process
    storage
    structure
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
  receivers = [ ports.flavors.startup.initramfs ];
  settings = structure "erofs" {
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
