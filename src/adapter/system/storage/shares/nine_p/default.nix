{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages) util-linux;
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
in
adapter {
  port = ports.system.storage.shares;
  name = "nine_p";
  receivers = [ ports.flavors.startup.initramfs ];
  implementation =
    { node, ... }:
    let
      options = "trans=virtio,version=9p2000.L,ro,msize=1048576";
      arguments = [
        "--mkdir"
        "--types"
        "9p"
        "--options"
        options
        node.tag
        "/mnt-root${node.mount_point}"
      ];
      mount = process.invocation "${util-linux}/bin/mount" arguments;
    in
    {
      contributions = [
        (contribution ports.flavors.startup.initramfs {
          modules.start = [
            "9p"
            "9pnet_virtio"
          ];
          steps.root = [
            (process.step "mount ${node.mount_point}" mount {
              predecessors = [ "root" ];
            })
          ];
        })
      ];
    };
}
