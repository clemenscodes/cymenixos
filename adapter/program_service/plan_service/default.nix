{
  core,
  plan_file,
  ...
}: let
  inherit (core.module_system) adapter contribution;
in
  adapter {
    port = core.services.ports.program_service;
    name = "plan_service";
    receivers = [core.services.ports.service_manager];
    implementation = {settings, ...}: {
      contributions = [
        (contribution core.services.ports.service_manager {
          services = [
            {
              inherit (settings) name;
              invocation = {
                program = "${plan_file.executable "service-${settings.name}" {inherit (settings) steps handoff rescue;}}";
              };
            }
          ];
        })
      ];
    };
  }
