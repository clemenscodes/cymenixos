{
  core,
  ports,
  ...
}:
let
  inherit (core.module_system) adapter contribution;
in
adapter {
  port = ports.flavors.virtualization.hardware;
  name = "qemu";
  receivers = [
    ports.flavors.startup.initramfs
    ports.flavors.startup.kernel
  ];
  implementation = _: {
    contributions = [
      (contribution ports.flavors.startup.initramfs {
        modules.start = [
          "virtio_pci"
          "virtio_blk"
        ];
      })
      (contribution ports.flavors.startup.kernel {
        parameters = [ "console=ttyS0,115200" ];
      })
    ];
  };
}
