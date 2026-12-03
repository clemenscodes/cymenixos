{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    ;
  inherit (packages) intel-gpu-tools microcode-intel;
  early_work = {
    modules.demand = [ "kvm_intel" ];
    prepended_archives = [ "${microcode-intel}/intel-ucode.img" ];
  };
  kernel_work = {
    parameters = [
      "i915.fastboot=1"
      "i915.enable_gvt=1"
    ];
  };
in
adapter {
  port = ports.system.hardware.processor;
  name = "intel";
  receivers = [
    ports.flavors.startup.initramfs
    ports.flavors.startup.kernel
    ports.flavors.base.hierarchy
  ];
  implementation = _: {
    contributions = [
      (contribution ports.flavors.startup.initramfs early_work)
      (contribution ports.flavors.startup.kernel kernel_work)
      (contribution ports.flavors.base.hierarchy {
        programs = [ intel-gpu-tools ];
      })
    ];
  };
}
