{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages) microcode-amd;
  inherit (core.module_system) adapter contribution;
  early_work = {
    modules.start = [ "kvm_amd" ];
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
