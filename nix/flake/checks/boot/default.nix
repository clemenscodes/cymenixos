{
  lib,
  machine_run,
  platform,
}:
let
  console = lib.recursiveUpdate machine_run.console_flavor {
    base.userland.adapter = "busybox";
  };
  machine = platform.machine {
    inherit (machine_run) system;
    flavors = {
      default_flavor = "console";
      inherit console;
    };
  };
in
machine_run.gate {
  name = "boot";
  inherit machine;
  report_tag = "BOOT";
  success_report = "cymenixos login:";
  success_commands = ''
    echo "[BOOT] the machine reached the login prompt."
  '';
}
