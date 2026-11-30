{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
in
adapter {
  port = ports.flavors.hardware.firmware.devices;
  name = "linux_firmware";
  receivers = [ ports.flavors.base.hierarchy ];
  settings = structure "linux_firmware" {
    packages = field (type.list type.derivation) {
      default = [ packages.linux-firmware ];
    };
  };
  implementation =
    { settings, ... }:
    {
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = settings.packages;
        })
      ];
    };
}
