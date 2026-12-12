{ cymenixos, ... }:
let
  ports.system.storage.unlocking.factors = {
    key = "system.storage.unlocking.factors.(factor)";
    dependencies = { };
  };
  firmware = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
    };
  };
  outcome =
    image:
    firmware.implementation {
      settings = {
        inherit image;
        modules = [ "spi_intel_pci" ];
      };
    };
in
[
  {
    name = "the firmware belongs to the factors and reaches no receiver";
    outcome = {
      port = firmware.port.key;
      inherit (firmware) name receivers;
    };
    expectation = {
      port = "system.storage.unlocking.factors.(factor)";
      name = "firmware";
      receivers = [ ];
    };
  }
  {
    name = "the firmware reads the flash of an Intel chipset unless it names another image";
    outcome = builtins.mapAttrs (
      _: field: field.default or null
    ) firmware.settings.fields;
    expectation = {
      image = "/dev/mtd0";
      modules = [ "spi_intel_pci" ];
    };
  }
  {
    name = "the key of the firmware is the image it reads, without a path";
    outcome = (outcome "/dev/mtd1").interface;
    expectation.key = {
      origin = "firmware";
      path = null;
      source = "/dev/mtd1";
      modules = [ "spi_intel_pci" ];
    };
  }
]
