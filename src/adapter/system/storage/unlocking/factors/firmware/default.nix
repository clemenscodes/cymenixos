{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    cost
    ports
    structure
    type
    ;
  flash_options = [
    "MTD"
    "MTD_SPI_NOR"
    "SPI"
    "SPI_INTEL_PCI"
    "SPI_MEM"
  ];
  measurement = builtins.readFile ./measurement/measurement.sh;
  emulated_image = "/sys/class/block/sda/size";
  refused_image = "/sys/class/block/sda/ro";
in
adapter {
  port = ports.system.storage.unlocking.factors;
  name = "firmware";
  kernel_interfaces = [ "linux" ];
  realizations = [ "emulation" ];
  settings = structure "firmware" {
    image = structure.field type.text {
      default = "/dev/mtd0";
      cost = cost.installation;
    };
    modules = structure.field (type.list type.text) {
      default = [ "spi_intel_pci" ];
      cost = cost.activation;
    };
  };
  implementation =
    { settings, ... }:
    {
      interface = {
        key = {
          origin = "firmware";
          path = null;
          source = settings.image;
          inherit measurement;
          inherit (settings) modules;
        };
        kernel.options = flash_options;
        realization.emulation = [
          {
            settings.adapters.firmware.image = emulated_image;
            firmware_image = emulated_image;
            refusal.settings.adapters.firmware.image = refused_image;
          }
        ];
      };
    };
}
