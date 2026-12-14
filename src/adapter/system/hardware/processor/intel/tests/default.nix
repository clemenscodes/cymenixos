{ cymenixos, ... }:
let
  inherit (builtins) filter head;
  ports = {
    system.hardware.processor = {
      key = "system.hardware.processor";
      dependencies = { };
    };
  };
  intel = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
      packages = {
        intel-gpu-tools = "/gpu-tools";
        microcode-intel = "/microcode";
        lib.optionals = condition: elements: if condition then elements else [ ];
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
      virtualization = true;
      tools = true;
    };
  };
  channel_presence = realization: name: realization.${name} != [ ];
  offered_channels =
    realization: filter (channel_presence realization) intel.realizations;
in
[
  {
    name = "an intel belongs to the processor and offers three channels of linux";
    outcome = {
      port = intel.port.key;
      inherit (intel) name realizations kernel_interfaces;
    };
    expectation = {
      port = "system.hardware.processor";
      name = "intel";
      realizations = [
        "early"
        "drivers"
        "root"
      ];
      kernel_interfaces = [ "linux" ];
    };
  }
  {
    name = "an intel by default leaves the graphics as the kernel has it and adds no tools";
    outcome = offered_channels plain.interface.realization;
    expectation = [ "early" ];
  }
  {
    name = "an intel whose graphics serve virtual machines and bring their tools offers all three";
    outcome = offered_channels graphics.interface.realization;
    expectation = [
      "early"
      "drivers"
      "root"
    ];
  }
  {
    name = "the initramfs offers kvm_intel by demand and prepends the microcode archive";
    outcome = head plain.interface.realization.early;
    expectation = {
      modules.demand = [ "kvm_intel" ];
      prepended_archives = [ "/microcode/intel-ucode.img" ];
    };
  }
  {
    name = "the kernel receives the parameter that lets the graphics serve virtual machines";
    outcome = head graphics.interface.realization.drivers;
    expectation.parameters = [ "i915.enable_gvt=1" ];
  }
  {
    name = "the root provides the tools of the graphics that a machine includes";
    outcome = head graphics.interface.realization.root;
    expectation.programs = [ "/gpu-tools" ];
  }
  {
    name = "a change of the graphics costs a reboot, since the kernel reads it at its start";
    outcome = intel.settings.fields.graphics.cost.name;
    expectation = "reboot";
  }
]
