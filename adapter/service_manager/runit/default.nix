{
  core,
  packages,
  plan_file,
}: let
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
  supervision_path = service_name: "/run/runit/supervise.${service_name}";
in
  adapter {
    port = core.services.ports.service_manager;
    name = "runit";
    receivers = [core.generation.ports.generation];
    implementation = {contributions, ...}: let
      services = builtins.concatMap (contribution: contribution.services or []) contributions;
      start_steps = builtins.concatMap (contribution: contribution.start_steps or []) contributions;
      service_directory = service:
        packages.linkFarm "service-${service.name}" [
          {
            name = "run";
            path = plan_file.executable "run" {handoff = service.invocation;};
          }
          {
            name = "supervise";
            path = supervision_path service.name;
          }
        ];
      service_directories = packages.linkFarm "services" (map (service: {
          inherit (service) name;
          path = service_directory service;
        })
        services);
      stages = packages.linkFarm "runit-stages" [
        {
          name = "1";
          path = plan_file.executable "1" {steps = start_steps;};
        }
        {
          name = "2";
          path = plan_file.executable "2" {
            handoff = (process.invocation "${packages.runit}/bin/runsvdir" ["-P" "/etc/service"]) // {environment.PATH = "${packages.runit}/bin";};
          };
        }
        {
          name = "3";
          path = plan_file.executable "3" {};
        }
      ];
    in {
      interface.init_program = "${packages.runit}/bin/runit";
      contributions = [
        (contribution core.generation.ports.generation {
          configuration_files = [
            {
              path = "/etc/runit";
              source = "${stages}";
            }
            {
              path = "/etc/service";
              source = "${service_directories}";
            }
          ];
          steps = map (service: process.step "supervision ${service.name}" (process.invocation "${packages.coreutils}/bin/mkdir" ["-p" (supervision_path service.name)]) {predecessors = ["runtime"];}) services;
        })
      ];
    };
  }
