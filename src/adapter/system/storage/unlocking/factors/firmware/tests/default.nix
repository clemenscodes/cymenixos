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
    name =
      "the firmware belongs to the factors and offers its emulated form in the channel"
      + " emulation alone";
    outcome = {
      port = firmware.port.key;
      inherit (firmware) name realizations;
    };
    expectation = {
      port = "system.storage.unlocking.factors.(factor)";
      name = "firmware";
      realizations = [ "emulation" ];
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
    outcome = (outcome "/dev/mtd1").interface.key;
    expectation = {
      origin = "firmware";
      path = null;
      source = "/dev/mtd1";
      modules = [ "spi_intel_pci" ];
      measurement = builtins.readFile ../measurement/measurement.sh;
    };
  }
  {
    name = "the kernel of an early image builds in the driver of the flash it reads";
    outcome = (outcome "/dev/mtd0").interface.kernel;
    expectation.options = [
      "MTD"
      "MTD_SPI_NOR"
      "SPI"
      "SPI_INTEL_PCI"
      "SPI_MEM"
    ];
  }
]
