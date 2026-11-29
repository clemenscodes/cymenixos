{
  core,
  packages,
  plan_file,
  ...
}: let
  inherit (core.module_system) adapter;
  inherit (core) process;
  step = name: program: arguments: predecessors: process.step name (process.invocation program arguments) {inherit predecessors;};
in
  adapter {
    port = core.startup.ports.initramfs;
    name = "cpio";
    implementation = {
      dependencies,
      contributions,
      ...
    }: let
      module_names = builtins.concatMap (contribution: contribution.modules or []) contributions;
      contributed_steps = builtins.concatMap (contribution: contribution.steps or []) contributions;
      modules_closure = packages.makeModulesClosure {
        kernel = dependencies.kernel.modules;
        rootModules = module_names;
        firmware = packages.emptyDirectory;
        allowMissing = true;
      };
      module_steps = map (module_name: step "module ${module_name}" "${packages.kmod}/bin/modprobe" ["-d" "${modules_closure}" module_name] ["system"]) module_names;
      base_steps = [
        (step "mount_points" "${packages.coreutils}/bin/mkdir" ["-p" "/dev" "/proc" "/sys" "/mnt-root"] [])
        (step "devices" "${packages.util-linux}/bin/mount" ["-t" "devtmpfs" "devtmpfs" "/dev"] ["mount_points"])
        (step "processes" "${packages.util-linux}/bin/mount" ["-t" "proc" "proc" "/proc"] ["mount_points"])
        (step "system" "${packages.util-linux}/bin/mount" ["-t" "sysfs" "sysfs" "/sys"] ["mount_points"])
        (step "modules" "${packages.coreutils}/bin/true" [] (["system"] ++ map (module_step: module_step.name) module_steps))
      ];
      plan = {
        steps = base_steps ++ module_steps ++ contributed_steps;
        handoff = {
          program = "${packages.util-linux}/bin/switch_root";
          arguments = [
            (process.text_argument "/mnt-root")
            (process.kernel_parameter_argument "init")
          ];
        };
        rescue = process.invocation "${packages.busybox}/bin/busybox" ["sh"];
      };
      initrd = packages.makeInitrdNG {
        compressor = "zstd";
        contents =
          [
            {
              source = plan_file.executable "init" plan;
              target = "/init";
            }
            {source = plan_file.program;}
            {source = packages.coreutils;}
            {source = packages.util-linux;}
            {source = packages.kmod;}
            {source = packages.busybox;}
            {source = modules_closure;}
          ]
          ++ map (contributed_step: {source = contributed_step.invocation.program;}) contributed_steps;
      };
    in {
      interface.image = "${initrd}/initrd";
    };
  }
