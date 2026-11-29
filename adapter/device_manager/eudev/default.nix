{
  core,
  packages,
  ...
}: let
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
in
  adapter {
    port = core.services.ports.device_manager;
    name = "eudev";
    receivers = [core.services.ports.service_manager];
    implementation = _: {
      contributions = [
        (contribution core.services.ports.service_manager {
          start_steps = [
            (process.step "device_daemon" (process.invocation "${packages.eudev}/bin/udevd" ["--daemon"]) {})
            (process.step "device_trigger" (process.invocation "${packages.eudev}/bin/udevadm" ["trigger" "--action=add"]) {predecessors = ["device_daemon"];})
            (process.step "device_settlement" (process.invocation "${packages.eudev}/bin/udevadm" ["settle"]) {predecessors = ["device_trigger"];})
          ];
        })
      ];
    };
  }
