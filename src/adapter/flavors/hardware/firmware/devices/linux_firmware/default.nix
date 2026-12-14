{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    ports
    structure
    type
    ;
  inherit (structure) field;
in
adapter {
  port = ports.flavors.hardware.firmware.devices;
  name = "linux_firmware";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "root"
    "early"
  ];
  required_realizations = [ "root" ];
  settings = structure "linux_firmware" {
    packages = field (type.list type.derivation) {
      default = [ cymenixos.packages.linux-firmware ];
    };
  };
  implementation =
    { settings, ... }:
    {
      interface.realization = {
        root = [ { programs = settings.packages; } ];
        early = [ { firmware = map toString settings.packages; } ];
      };
    };
}
