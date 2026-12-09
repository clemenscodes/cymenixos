{
  lib,
  emulation,
  platform,
}:
{
  name = "boot";
  machine =
    walk_flavor:
    platform.machine {
      inherit (emulation) system;
      flavors = {
        default_flavor = "console";
        console = lib.recursiveUpdate emulation.console_flavor (
          lib.recursiveUpdate { base.userland.adapter = "busybox"; } walk_flavor
        );
      };
    };
  success_report = "cymenixos login:";
}
