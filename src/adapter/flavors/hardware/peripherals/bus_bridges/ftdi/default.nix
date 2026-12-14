{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    ports
    ;
  products = [
    "6010"
    "6011"
    "6014"
  ];
  product_match =
    product:
    ''SUBSYSTEM=="usb", ATTRS{idVendor}=="0403", ATTRS{idProduct}=="${product}"'';
  bridge_kind = {
    name = "bus_bridge";
    matches = map product_match products;
  };
in
adapter {
  port = ports.flavors.hardware.peripherals.bus_bridges;
  name = "ftdi";
  kernel_interfaces = [ "linux" ];
  realizations = [ "devices" ];
  implementation = _: {
    interface.realization.devices = [ { kinds = [ bridge_kind ]; } ];
  };
}
