{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    ;
  inherit (packages) microcode-amd;
  early_work = {
    modules.demand = [ "kvm_amd" ];
    prepended_archives = [ "${microcode-amd}/amd-ucode.img" ];
  };
in
adapter {
  port = ports.system.hardware.processor;
  name = "amd";
  kernel_interfaces = [ "linux" ];
  realizations = [ "early" ];
  implementation = _: {
    interface.realization.early = [ early_work ];
  };
}
