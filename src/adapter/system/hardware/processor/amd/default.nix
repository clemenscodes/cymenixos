{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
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
  receivers = [ ports.flavors.startup.initramfs ];
  implementation = _: {
    contributions = [ (contribution ports.flavors.startup.initramfs early_work) ];
  };
}
