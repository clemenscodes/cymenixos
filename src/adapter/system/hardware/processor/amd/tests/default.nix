{ cymenixos, ... }:
let
  inherit (builtins) head;
  ports = {
    system.hardware.processor = {
      key = "system.hardware.processor";
      dependencies = { };
    };
  };
  amd = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
      packages.microcode-amd = "/microcode";
    };
  };
  outcome = amd.implementation { };
in
[
  {
    name = "an amd belongs to the processor and offers the channel early of linux";
    outcome = {
      port = amd.port.key;
      inherit (amd) name realizations kernel_interfaces;
    };
    expectation = {
      port = "system.hardware.processor";
      name = "amd";
      realizations = [ "early" ];
      kernel_interfaces = [ "linux" ];
    };
  }
  {
    name = "the initramfs starts with the microcode and offers kvm_amd by demand";
    outcome = head outcome.interface.realization.early;
    expectation = {
      modules.demand = [ "kvm_amd" ];
      prepended_archives = [ "/microcode/amd-ucode.img" ];
    };
  }
]
