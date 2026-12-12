{ cymenixos, ... }:
let
  inherit (builtins) catAttrs;
  inherit (cymenixos)
    adapter
    contribution
    plan_file
    ports
    process
    ;
  inherit (cymenixos.packages)
    busybox
    coreutils
    emptyDirectory
    kmod
    lib
    makeInitrdNG
    makeModulesClosure
    runCommand
    symlinkJoin
    util-linux
    ;
  inherit (lib) unique;
  inherit (process) program_step;
  inherit (contribution) values;
  step_names = catAttrs "name";
  marker = process.marker_step "${coreutils}/bin/true";
  device_mount_arguments = [
    "--types"
    "devtmpfs"
    "devtmpfs"
    "/dev"
  ];
  proc_mount_arguments = [
    "--types"
    "proc"
    "proc"
    "/proc"
  ];
  sysfs_mount_arguments = [
    "--types"
    "sysfs"
    "sysfs"
    "/sys"
  ];
  mount_predecessors = [ "mount_points" ];
  mount_point_arguments = [
    "--parents"
    "/dev"
    "/proc"
    "/sys"
    "/run"
    "/mnt-root"
  ];
  mount =
    name: arguments: predecessors:
    program_step name "${util-linux}/bin/mount" arguments predecessors;
  module_program = "${kmod}/bin/modprobe";
  directory_program = "${coreutils}/bin/mkdir";
  root_mount_point_arguments = [
    "--parents"
    "/mnt-root/dev"
    "/mnt-root/proc"
    "/mnt-root/sys"
    "/mnt-root/run"
  ];
  content_source = content: { source = content; };
  file_content = file: {
    inherit (file) source;
    target = file.path;
  };
  rescue_shell = cymenixos.linux.rescue_shell.program;
  rescue_invocations = {
    omission = null;
    shell = process.invocation rescue_shell [ ];
  };
  rescue_contents = {
    omission = [ ];
    shell = [ { source = rescue_shell; } ];
  };
in
adapter {
  port = ports.flavors.startup.initramfs;
  name = "cpio";
  implementation =
    {
      node,
      dependencies,
      contributions,
      ...
    }:
    let
      contributed_modules = kind: values [ "modules" kind ] contributions;
      start_modules = node.modules.start ++ contributed_modules "start";
      demand_modules = node.modules.demand ++ contributed_modules "demand";
      module_names = unique start_modules;
      demand_module_names = unique demand_modules;
      early_steps = kind: values [ "steps" kind ] contributions;
      console_steps = early_steps "console";
      block_device_steps = early_steps "block_device";
      resumption_steps = early_steps "resumption";
      device_steps = early_steps "devices";
      completion_steps = early_steps "completion";
      root_steps = early_steps "root";
      contributed_steps =
        console_steps
        ++ device_steps
        ++ block_device_steps
        ++ resumption_steps
        ++ root_steps;
      firmware_packages = values [ "firmware" ] contributions;
      firmware_source =
        if firmware_packages == [ ] then
          emptyDirectory
        else
          symlinkJoin {
            name = "initramfs-firmware-source";
            paths = firmware_packages;
          };
      modules_closure = makeModulesClosure {
        kernel = dependencies.kernel.modules;
        rootModules = module_names ++ demand_module_names;
        firmware = firmware_source;
        allowMissing = false;
      };
      firmware_directory = runCommand "initramfs-firmware" { } ''
        mkdir "$out"
        if [ -d ${modules_closure}/lib/firmware ]; then
          cp --recursive ${modules_closure}/lib/firmware/. "$out/"
        fi
      '';
      module_step =
        module_name:
        let
          arguments = [
            "--dirname"
            "${modules_closure}"
            module_name
          ];
        in
        program_step "module ${module_name}" module_program arguments [ "system" ];
      module_steps = map module_step module_names;
      resumption_names = step_names resumption_steps;
      resumption_predecessors = [ "block_devices" ] ++ resumption_names;
      base_steps = [
        (program_step "mount_points" directory_program mount_point_arguments [ ])
        (mount "devices" device_mount_arguments mount_predecessors)
        (mount "processes" proc_mount_arguments mount_predecessors)
        (mount "system" sysfs_mount_arguments mount_predecessors)
        (marker "modules" ([ "system" ] ++ step_names module_steps))
        (marker "console" ([ "devices" ] ++ step_names console_steps))
        (marker "device_preparation" ([ "modules" ] ++ step_names device_steps))
        (marker "block_devices" (
          [ "device_preparation" ] ++ step_names block_device_steps
        ))
        (marker "resumption" resumption_predecessors)
      ];
      root_mount_point_step =
        program_step "root_mount_points" directory_program root_mount_point_arguments
          ([ "resumption" ] ++ step_names root_steps);
      steps_before_exit =
        base_steps ++ module_steps ++ contributed_steps ++ [ root_mount_point_step ];
      exit_predecessors = step_names steps_before_exit;
      completion_step =
        completing_step:
        completing_step
        // {
          predecessors = completing_step.predecessors ++ exit_predecessors;
        };
      plan = {
        steps = steps_before_exit ++ map completion_step completion_steps;
        handoff = {
          program = "${util-linux}/bin/switch_root";
          arguments = [
            (process.argument.text "/mnt-root")
            (process.argument.kernel_parameter "init")
          ];
        };
        rescue = rescue_invocations.${node.rescue};
      };
      fixed_contents = [
        {
          source = plan_file.executable "init" plan;
          target = "/init";
        }
        { source = plan_file.program; }
        { source = coreutils; }
        { source = util-linux; }
        { source = kmod; }
        { source = busybox; }
      ]
      ++ rescue_contents.${node.rescue}
      ++ [
        { source = modules_closure; }
        {
          source = "${modules_closure}/lib/modules";
          target = "/lib/modules";
        }
        {
          source = firmware_directory;
          target = "/lib/firmware";
        }
        {
          source = module_program;
          target = "/sbin/modprobe";
        }
      ];
      step_content = contributed_step: {
        source = contributed_step.invocation.program;
      };
      step_contents = map step_content (contributed_steps ++ completion_steps);
      content_paths = values [ "contents" ] contributions;
      contributed_files = map file_content (values [ "files" ] contributions);
      contributed_contents = map content_source content_paths;
      initrd = makeInitrdNG {
        compressor = "zstd";
        prepend = values [ "prepended_archives" ] contributions;
        contents =
          fixed_contents ++ step_contents ++ contributed_contents ++ contributed_files;
      };
    in
    {
      interface = {
        image = "${initrd}/initrd";
        modules = "${modules_closure}";
      };
    };
}
