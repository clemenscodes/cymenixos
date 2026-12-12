{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    cost
    ports
    structure
    type
    ;
in
adapter {
  port = ports.system.storage.unlocking.factors;
  name = "firmware";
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
      interface.key = {
        origin = "firmware";
        path = null;
        source = settings.image;
        inherit (settings) modules;
      };
    };
}
