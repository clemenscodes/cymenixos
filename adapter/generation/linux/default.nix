{
  core,
  packages,
  plan_file,
}: let
  inherit (core.module_system) adapter;
  inherit (core) process;
in
  adapter {
    port = core.generation.ports.generation;
    name = "linux";
    implementation = {
      dependencies,
      contributions,
      ...
    }: let
      configuration_files = builtins.concatMap (contribution: contribution.configuration_files or []) contributions;
      contributed_steps = builtins.concatMap (contribution: contribution.steps or []) contributions;
      file_steps =
        builtins.concatMap (configuration_file: [
          (process.step "directory ${configuration_file.path}" (process.invocation "${packages.coreutils}/bin/mkdir" ["-p" (dirOf configuration_file.path)]) {predecessors = ["runtime"];})
          (process.step "file ${configuration_file.path}" (process.invocation "${packages.coreutils}/bin/ln" ["-sfn" configuration_file.source configuration_file.path]) {predecessors = ["directory ${configuration_file.path}"];})
        ])
        configuration_files;
      base_steps = [
        (process.step "runtime" (process.invocation "${packages.util-linux}/bin/mount" ["-t" "tmpfs" "tmpfs" "/run"]) {})
        (process.step "configuration" (process.invocation "${packages.coreutils}/bin/true" []) {predecessors = map (file_step: file_step.name) file_steps;})
      ];
      activation = plan_file.executable "activation" {
        steps = base_steps ++ file_steps ++ contributed_steps;
        handoff = process.invocation dependencies.service_manager.init_program [];
        rescue = process.invocation "${packages.busybox}/bin/busybox" ["sh"];
      };
      generation = packages.linkFarm "generation" [
        {
          name = "activation";
          path = activation;
        }
        {
          name = "kernel";
          path = dependencies.kernel.image;
        }
        {
          name = "initramfs";
          path = dependencies.initramfs.image;
        }
      ];
    in {
      interface = {
        path = "${generation}";
        parameters = dependencies.kernel.parameters ++ ["init=${generation}/activation"];
        kernel = dependencies.kernel.image;
        initramfs = dependencies.initramfs.image;
      };
    };
  }
