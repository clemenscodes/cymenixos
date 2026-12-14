{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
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
  kernel_interfaces = [ "linux" ];
  realizations = [
    "early"
    "drivers"
  ];
  settings = structure "qemu" {
    consoles = field (type.list type.text) { default = [ "ttyS0,115200" ]; };
  };
  implementation =
    { settings, ... }:
    {
      interface.realization = {
        early = [
          {
            modules.start = [
              "virtio_pci"
              "virtio_blk"
            ];
            modules.demand = [ "ata_piix" ];
          }
        ];
        drivers = [
          {
            parameters = map console_parameter settings.consoles;
          }
        ];
      };
    };
}
