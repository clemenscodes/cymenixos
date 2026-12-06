{
  lib,
  emulation,
  platform,
}:
let
  console = lib.recursiveUpdate emulation.console_flavor {
    base.userland.adapter = "busybox";
  };
  machine = platform.machine {
    inherit (emulation) system;
    flavors = {
      default_flavor = "console";
      inherit console;
    };
  };
in
emulation.gate {
  name = "boot";
  inherit machine;
  report_tag = "boot";
  success_report = "cymenixos login:";
}
