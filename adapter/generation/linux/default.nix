{
  core,
  packages,
  plan_file,
  transition_program,
}: let
  inherit (core.module_system) adapter structure type;
  inherit (core) process;
  marker_step = name: predecessors: process.step name (process.invocation "${packages.coreutils}/bin/true" []) {inherit predecessors;};
in
  adapter {
    port = core.generation.ports.generation;
    name = "linux";
    settings = structure.closed "linux generation" {
      accounts = structure.field type.text {default = "[]";};
      manifest = structure.field type.text {default = "[]";};
    };
    implementation = {
      settings,
      dependencies,
      contributions,
      ...
    }: let
      configuration_files = builtins.concatMap (contribution: contribution.configuration_files or []) contributions;
      boot_steps = builtins.concatMap (contribution: contribution.steps or []) contributions;
      transition_steps = builtins.concatMap (contribution: contribution.transition_steps or []) contributions;
      activation = plan_file.executable "activation" {
        steps =
          [
            (process.step "runtime" (process.invocation "${packages.util-linux}/bin/mount" ["-t" "tmpfs" "tmpfs" "/run"]) {})
            (process.step "activation" {
                program = "${transition_program}/bin/cymenixos";
                arguments = [
                  (process.text_argument "activate")
                  (process.kernel_parameter_argument "init")
                ];
              } {
                predecessors = ["runtime"];
              })
          ]
          ++ boot_steps
          ++ transition_steps;
        handoff = process.invocation dependencies.service_manager.init_program [];
        rescue = process.invocation "${packages.busybox}/bin/busybox" ["sh"];
      };
      switch = plan_file.executable "switch" {
        steps =
          [
            (marker_step "runtime" [])
            (marker_step "activation" ["runtime"])
          ]
          ++ transition_steps;
      };
      configuration_record = packages.writeText "configuration.json" (builtins.toJSON (map (configuration_file: {
          inherit (configuration_file) path;
          target = configuration_file.source;
        })
        configuration_files));
      accounts_record = packages.writeText "accounts.json" settings.accounts;
      manifest_record = packages.writeText "manifest.json" settings.manifest;
      boot_entries =
        if dependencies.bootloader == null
        then []
        else [
          {
            name = "boot.json";
            path = packages.writeText "boot.json" (builtins.toJSON {
              kernel = dependencies.kernel.image;
              initramfs = dependencies.initramfs.image;
              inherit (dependencies.kernel) parameters;
              inherit (dependencies.bootloader) menu_path menu_header entry_template boot_directory boot_mount_point;
            });
          }
        ];
      generation = packages.linkFarm "generation" ([
          {
            name = "activation";
            path = activation;
          }
          {
            name = "switch";
            path = switch;
          }
          {
            name = "kernel";
            path = dependencies.kernel.image;
          }
          {
            name = "initramfs";
            path = dependencies.initramfs.image;
          }
          {
            name = "configuration.json";
            path = configuration_record;
          }
          {
            name = "accounts.json";
            path = accounts_record;
          }
          {
            name = "manifest.json";
            path = manifest_record;
          }
        ]
        ++ boot_entries);
      parameters = dependencies.kernel.parameters ++ ["init=${generation}/activation"];
    in {
      interface = {
        path = "${generation}";
        inherit parameters;
        kernel = dependencies.kernel.image;
        initramfs = dependencies.initramfs.image;
      };
    };
  }
