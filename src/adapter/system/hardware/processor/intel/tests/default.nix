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
        lib.optional = condition: element: if condition then [ element ] else [ ];
      };
    };
  };
  outcome =
    value:
    intel.implementation {
      settings = cymenixos.filling {
        type = intel.settings;
        inherit value;
      };
    };
  plain = outcome { };
  graphics = outcome {
    graphics = {
      virtualization = "activation";
      tools = "inclusion";
    };
  };
  receiver_key = contribution: contribution.receiver.key;
  contribution_value = index: (elemAt graphics.contributions index).value;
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
    name = "an intel by default leaves the graphics as the kernel has it and adds no tools";
    outcome = map receiver_key plain.contributions;
    expectation = [ "flavors.(flavor).startup.initramfs" ];
  }
  {
    name = "an intel whose graphics serve virtual machines and bring their tools reaches all three";
    outcome = map receiver_key graphics.contributions;
    expectation = [
      "flavors.(flavor).startup.initramfs"
      "flavors.(flavor).startup.kernel"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "the initramfs offers kvm_intel by demand and prepends the microcode archive";
    outcome = (elemAt plain.contributions 0).value;
    expectation = {
      modules.demand = [ "kvm_intel" ];
      prepended_archives = [ "/microcode/intel-ucode.img" ];
    };
  }
  {
    name = "the kernel receives the parameter that lets the graphics serve virtual machines";
    outcome = contribution_value 1;
    expectation.parameters = [ "i915.enable_gvt=1" ];
  }
  {
    name = "the hierarchy provides the tools of the graphics that a machine includes";
    outcome = contribution_value 2;
    expectation.programs = [ "/gpu-tools" ];
  }
  {
    name = "a change of the graphics costs a reboot, since the kernel reads it at its start";
    outcome = intel.settings.fields.graphics.cost.name;
    expectation = "reboot";
  }
]
