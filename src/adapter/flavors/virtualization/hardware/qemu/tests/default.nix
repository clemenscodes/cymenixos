{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    head
    ;
  inherit (cymenixos) filling;
  adapter = cymenixos.tree.nodes."flavors/virtualization/hardware".adapters.qemu;
  implementation =
    consoles:
    adapter.implementation {
      settings = { inherit consoles; };
    };
  outcome = implementation [ "ttyS0,115200" ];
  offered_value = channel: head outcome.interface.realization.${channel};
in
[
  {
    name = "qemu offers its realization in the channels early and drivers";
    outcome = attrNames outcome.interface.realization;
    expectation = [
      "drivers"
      "early"
    ];
  }
  {
    name = "qemu starts the modules of the virtual block device";
    outcome = (offered_value "early").modules.start;
    expectation = [
      "virtio_pci"
      "virtio_blk"
    ];
  }
  {
    name = "qemu demands the controller of its optical drive";
    outcome = (offered_value "early").modules.demand;
    expectation = [ "ata_piix" ];
  }
  {
    name = "qemu puts the console on the first serial line by default";
    outcome =
      (filling {
        type = adapter.settings;
        value = { };
      }).consoles;
    expectation = [ "ttyS0,115200" ];
  }
  {
    name = "every console of the settings becomes a parameter, in its order";
    outcome =
      (head
        (implementation [
          "ttyS0,115200"
          "tty0"
        ]).interface.realization.drivers
      ).parameters;
    expectation = [
      "console=ttyS0,115200"
      "console=tty0"
    ];
  }
]
