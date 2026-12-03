{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    ports
    structure
    type
    ;
  inherit (structure) field;
  console_parameter = console: "console=${console}";
in
adapter {
  port = ports.flavors.virtualization.hardware;
  name = "qemu";
  receivers = [
    ports.flavors.startup.initramfs
    ports.flavors.startup.kernel
  ];
  settings = structure "qemu" {
    consoles = field (type.list type.text) { default = [ "ttyS0,115200" ]; };
  };
  implementation =
    { settings, ... }:
    {
      contributions = [
        (contribution ports.flavors.startup.initramfs {
          modules.start = [
            "virtio_pci"
            "virtio_blk"
          ];
          modules.demand = [ "ata_piix" ];
        })
        (contribution ports.flavors.startup.kernel {
          parameters = map console_parameter settings.consoles;
        })
      ];
    };
}
