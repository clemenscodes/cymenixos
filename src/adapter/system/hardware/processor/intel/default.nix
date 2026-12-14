{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    cost
    packages
    ports
    structure
    type
    ;
  inherit (packages.lib) optionals;
  inherit (packages) intel-gpu-tools microcode-intel;
  inherit (structure) field;
  graphics = structure "intel graphics" {
    virtualization = field type.boolean { default = false; };
    tools = field type.boolean { default = false; };
  };
  early_work = {
    modules.demand = [ "kvm_intel" ];
    prepended_archives = [ "${microcode-intel}/intel-ucode.img" ];
  };
  kernel_work.parameters = [ "i915.enable_gvt=1" ];
  root_work.programs = [ intel-gpu-tools ];
in
adapter {
  port = ports.system.hardware.processor;
  name = "intel";
  settings = structure "intel" {
    graphics = field graphics {
      default = {
        virtualization = false;
        tools = false;
      };
      cost = cost.reboot;
    };
  };
  kernel_interfaces = [ "linux" ];
  realizations = [
    "early"
    "drivers"
    "root"
  ];
  required_realizations = [ "root" ];
  implementation =
    { settings, ... }:
    let
      virtualization_presence = settings.graphics.virtualization;
      tools_presence = settings.graphics.tools;
    in
    {
      interface.realization = {
        early = [ early_work ];
        drivers = optionals virtualization_presence [ kernel_work ];
        root = optionals tools_presence [ root_work ];
      };
    };
}
