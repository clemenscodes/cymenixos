{ emulation, platform }:
let
  system = removeAttrs emulation.system [ "users" ];
  flavor.startup = {
    kernel = {
      adapter = "linux";
      parameters = [
        "quiet"
        "console=ttyS0,115200"
      ];
    };
    initramfs = {
      adapter = "cpio";
      adapters.cpio.modules.start = [
        "virtio_pci"
        "virtio_blk"
      ];
    };
    init.adapter = "shell";
  };
  flavor.base = {
    userland.adapter = "busybox";
  };
  machine = platform.machine {
    inherit system;
    flavors = {
      default_flavor = "minimal";
      minimal = flavor;
    };
  };
in
emulation.gate {
  name = "minimal";
  inherit machine;
  boot_source = "kernel";
  report_tag = "minimal";
  boot_report = "cymenixos: the shell of the console";
  console_inputs = [
    {
      prompt = "# ";
      text = "echo probe: the minimal system answers $((40 + 2))";
    }
  ];
  success_report = "probe: the minimal system answers 42";
}
