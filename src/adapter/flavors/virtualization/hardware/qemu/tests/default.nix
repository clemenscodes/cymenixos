{ platform, ... }:
let
  inherit (builtins)
    concatStringsSep
    elemAt
    map
    ;
  adapter = platform.tree.nodes."flavors/virtualization/hardware".adapters.qemu;
  outcome = adapter.implementation { };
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
    name = "qemu demands no module of the initramfs";
    outcome = (contributed 0).modules.demand or [ ];
    expectation = [ ];
  }
  {
    name = "qemu puts the console on the first serial line";
    outcome = (contributed 1).parameters;
    expectation = [ "console=ttyS0,115200" ];
  }
]
