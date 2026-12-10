{ cymenixos, ... }:
let
  inherit (builtins) head;
  node = cymenixos.tree.nodes."flavors/hardware/peripherals/bus_bridges";
  inherit (node.adapters) ftdi;
  outcome = ftdi.implementation {
    node = { };
    settings = { };
    contributions = [ ];
    dependencies = { };
    collection = { };
    entries = {
      flavor = "desktop";
      adapter = "ftdi";
    };
    manifest = { };
    context = { };
  };
  receiver_key = contribution: contribution.receiver.key;
  devices = (head outcome.contributions).value;
in
[
  {
    name = "ftdi contributes to the device manager alone";
    outcome = map receiver_key outcome.contributions;
    expectation = [ "flavors.(flavor).hardware.devices" ];
  }
  {
    name = "ftdi names the FT2232H, the FT4232H and the FT232H as bridges of buses";
    outcome = devices.kinds;
    expectation = [
      {
        name = "bus_bridge";
        matches = [
          ''SUBSYSTEM=="usb", ATTRS{idVendor}=="0403", ATTRS{idProduct}=="6010"''
          ''SUBSYSTEM=="usb", ATTRS{idVendor}=="0403", ATTRS{idProduct}=="6011"''
          ''SUBSYSTEM=="usb", ATTRS{idVendor}=="0403", ATTRS{idProduct}=="6014"''
        ];
      }
    ];
  }
]
