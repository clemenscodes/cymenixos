{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    cost
    packages
    ports
    structure
    type
    ;
  inherit (packages.lib) optional;
  inherit (packages) intel-gpu-tools microcode-intel;
  inherit (structure) field;
  inclusion = type.enumeration [
    "inclusion"
    "omission"
  ];
  activation = type.enumeration [
    "activation"
    "omission"
  ];
  graphics = structure "intel graphics" {
    virtualization = field activation { default = "omission"; };
    tools = field inclusion { default = "omission"; };
  };
  early_work = {
    modules.demand = [ "kvm_intel" ];
    prepended_archives = [ "${microcode-intel}/intel-ucode.img" ];
  };
  kernel_work.parameters = [ "i915.enable_gvt=1" ];
  hierarchy_work.programs = [ intel-gpu-tools ];
in
adapter {
  port = ports.system.hardware.processor;
  name = "intel";
  settings = structure "intel" {
    graphics = field graphics {
      default = {
        virtualization = "omission";
        tools = "omission";
      };
      cost = cost.reboot;
    };
  };
  receivers = [
    ports.flavors.startup.initramfs
    ports.flavors.startup.kernel
    ports.flavors.base.hierarchy
  ];
  implementation =
    { settings, ... }:
    let
      virtualization_presence = settings.graphics.virtualization == "activation";
      tools_presence = settings.graphics.tools == "inclusion";
      kernel_contributions = optional virtualization_presence (
        contribution ports.flavors.startup.kernel kernel_work
      );
      hierarchy_contributions = optional tools_presence (
        contribution ports.flavors.base.hierarchy hierarchy_work
      );
    in
    {
      contributions = [
        (contribution ports.flavors.startup.initramfs early_work)
      ]
      ++ kernel_contributions
      ++ hierarchy_contributions;
    };
}
