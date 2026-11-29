{core, ...}: let
  inherit (core.module_system) adapter contribution;
in
  adapter {
    port = core.hardware.ports.model;
    name = "qemu";
    receivers = [core.startup.ports.initramfs core.startup.ports.kernel];
    implementation = _: {
      contributions = [
        (contribution core.startup.ports.initramfs {modules = ["virtio_pci" "virtio_blk"];})
        (contribution core.startup.ports.kernel {parameters = ["console=ttyS0,115200"];})
      ];
    };
  }
