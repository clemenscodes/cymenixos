{ cymenixos, ... }:
let
  inherit (cymenixos.packages)
    callPackage
    linuxPackages
    openrazer-daemon
    polychromatic
    ;
  inherit (cymenixos)
    adapter
    ports
    ;
  group_name = "pointer_configuration";
  driver_source = linuxPackages.openrazer.src;
  pointer_rules = callPackage ./pointer_rules {
    inherit driver_source group_name;
  };
  pointer_kind = {
    name = group_name;
    matches = [ ''SUBSYSTEMS=="usb|input|hid", ATTRS{idVendor}=="1532"'' ];
  };
in
adapter {
  port = ports.flavors.hardware.peripherals.input.pointers;
  name = "openrazer";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "devices"
    "drivers"
    "root"
  ];
  required_realizations = [ "root" ];
  implementation = _: {
    interface.realization = {
      devices = [
        {
          kinds = [ pointer_kind ];
          rules.derivations = [ pointer_rules ];
        }
      ];
      drivers = [ { modules.sets = [ { path = [ "openrazer" ]; } ]; } ];
      root = [
        {
          programs = [
            openrazer-daemon
            polychromatic
          ];
        }
      ];
    };
  };
}
