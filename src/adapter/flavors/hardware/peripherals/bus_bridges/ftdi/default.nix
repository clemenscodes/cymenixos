{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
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
  receivers = [ ports.flavors.hardware.devices ];
  implementation = _: {
    contributions = [
      (contribution ports.flavors.hardware.devices { kinds = [ bridge_kind ]; })
    ];
  };
}
