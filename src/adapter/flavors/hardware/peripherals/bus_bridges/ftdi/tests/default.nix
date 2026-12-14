{ cymenixos, ... }:
let
  inherit (builtins) attrNames head;
  node = cymenixos.tree.nodes."flavors/hardware/peripherals/bus_bridges";
  inherit (node.adapters) ftdi;
  outcome = ftdi.implementation {
    node = { };
    settings = { };
    dependencies = { };
    collection = { };
    entries = {
      flavor = "desktop";
      adapter = "ftdi";
    };
    manifest = { };
    context = { };
  };
  inherit (outcome.interface) realization;
  devices = head realization.devices;
in
[
  {
    name = "ftdi offers its realization in the channel devices alone";
    outcome = attrNames realization;
    expectation = [ "devices" ];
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
