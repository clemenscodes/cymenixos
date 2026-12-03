{ cymenixos, ... }:
let
  inherit (builtins) elemAt;
  ports = {
    system.hardware.processor = {
      key = "system.hardware.processor";
      dependencies = { };
    };
    flavors = {
      startup = {
        initramfs.key = "flavors.(flavor).startup.initramfs";
        kernel.key = "flavors.(flavor).startup.kernel";
      };
      base.hierarchy.key = "flavors.(flavor).base.hierarchy";
    };
  };
  intel = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
      packages = {
        intel-gpu-tools = "/gpu-tools";
        microcode-intel = "/microcode";
      };
    };
  };
  outcome = intel.implementation { };
  receiver_key = contribution: contribution.receiver.key;
  contribution_value = index: (elemAt outcome.contributions index).value;
in
[
  {
    name = "an intel belongs to the processor and reaches three receivers";
    outcome = {
      port = intel.port.key;
      inherit (intel) name;
      receivers = map (receiver: receiver.key) intel.receivers;
    };
    expectation = {
      port = "system.hardware.processor";
      name = "intel";
      receivers = [
        "flavors.(flavor).startup.initramfs"
        "flavors.(flavor).startup.kernel"
        "flavors.(flavor).base.hierarchy"
      ];
    };
  }
  {
    name = "an intel has no settings";
    outcome = intel.settings.fields;
    expectation = { };
  }
  {
    name = "an intel contributes to the initramfs, the kernel and the hierarchy";
    outcome = map receiver_key outcome.contributions;
    expectation = [
      "flavors.(flavor).startup.initramfs"
      "flavors.(flavor).startup.kernel"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "the initramfs offers kvm_intel by demand and prepends the microcode archive";
    outcome = contribution_value 0;
    expectation = {
      modules.demand = [ "kvm_intel" ];
      prepended_archives = [ "/microcode/intel-ucode.img" ];
    };
  }
  {
    name = "the kernel receives the parameters of the graphics of the processor";
    outcome = contribution_value 1;
    expectation.parameters = [
      "i915.fastboot=1"
      "i915.enable_gvt=1"
    ];
  }
  {
    name = "the hierarchy provides the tools of the graphics of the processor";
    outcome = contribution_value 2;
    expectation.programs = [ "/gpu-tools" ];
  }
]
