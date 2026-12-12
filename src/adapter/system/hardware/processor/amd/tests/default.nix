{ cymenixos, ... }:
let
  inherit (builtins) head;
  ports = {
    system.hardware.processor = {
      key = "system.hardware.processor";
      dependencies = { };
    };
    flavors.startup.initramfs.key = "flavors.(flavor).startup.initramfs";
  };
  amd = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
      packages.microcode-amd = "/microcode";
    };
  };
  outcome = amd.implementation { };
  early_contribution = head outcome.contributions;
in
[
  {
    name = "an amd belongs to the processor and reaches the initramfs";
    outcome = {
      port = amd.port.key;
      inherit (amd) name;
      receivers = map (receiver: receiver.key) amd.receivers;
    };
    expectation = {
      port = "system.hardware.processor";
      name = "amd";
      receivers = [ "flavors.(flavor).startup.initramfs" ];
    };
  }
  {
    name = "the initramfs starts with the microcode and offers kvm_amd by demand";
    outcome = {
      receiver = early_contribution.receiver.key;
      inherit (early_contribution) value;
    };
    expectation = {
      receiver = "flavors.(flavor).startup.initramfs";
      value = {
        modules.demand = [ "kvm_amd" ];
        prepended_archives = [ "/microcode/amd-ucode.img" ];
      };
    };
  }
]
