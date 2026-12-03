{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    elemAt
    map
    ;
  inherit (cymenixos) filling;
  adapter = cymenixos.tree.nodes."flavors/virtualization/hardware".adapters.qemu;
  implementation =
    consoles:
    adapter.implementation {
      settings = { inherit consoles; };
    };
  outcome = implementation [ "ttyS0,115200" ];
  contributed = position: (elemAt outcome.contributions position).value;
in
[
  {
    name = "qemu contributes to the initramfs and the kernel";
    outcome = map (
      contribution: concatStringsSep "." contribution.receiver.path
    ) outcome.contributions;
    expectation = [
      "flavors.startup.initramfs"
      "flavors.startup.kernel"
    ];
  }
  {
    name = "qemu starts the modules of the virtual block device";
    outcome = (contributed 0).modules.start;
    expectation = [
      "virtio_pci"
      "virtio_blk"
    ];
  }
  {
    name = "qemu demands the controller of its optical drive";
    outcome = (contributed 0).modules.demand;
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
      (elemAt
        (implementation [
          "ttyS0,115200"
          "tty0"
        ]).contributions
        1
      ).value.parameters;
    expectation = [
      "console=ttyS0,115200"
      "console=tty0"
    ];
  }
]
