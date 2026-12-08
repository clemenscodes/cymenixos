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
in
adapter {
  port = ports.flavors.hardware.firmware.devices;
  name = "linux_firmware";
  receivers = [
    ports.flavors.base.hierarchy
    ports.flavors.startup.initramfs
  ];
  settings = structure "linux_firmware" {
    packages = field (type.list type.derivation) {
      default = [ cymenixos.packages.linux-firmware ];
    };
  };
  implementation =
    { settings, ... }:
    {
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = settings.packages;
        })
        (contribution ports.flavors.startup.initramfs {
          firmware = map toString settings.packages;
        })
      ];
    };
}
