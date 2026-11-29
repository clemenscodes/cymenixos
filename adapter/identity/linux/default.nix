{
  core,
  packages,
  ...
}: let
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
in
  adapter {
    port = core.identity.ports.identity;
    name = "linux";
    receivers = [core.generation.ports.generation];
    implementation = {settings, ...}: {
      contributions = [
        (contribution core.generation.ports.generation {
          configuration_files = [
            {
              path = "/etc/hostname";
              source = "${packages.writeText "hostname" "${settings.host_name}\n"}";
            }
          ];
          transition_steps = [
            (process.step "host_name" (process.invocation "${packages.busybox}/bin/hostname" [settings.host_name]) {})
          ];
        })
      ];
    };
  }
