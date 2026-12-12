{ cymenixos, ... }:
let
  inherit (builtins)
    elem
    elemAt
    filter
    length
    fromJSON
    head
    map
    match
    toJSON
    ;
  inherit (cymenixos) process;
  adapter = cymenixos.tree.nodes."flavors/base/hierarchy".adapters.linux;
  store_path = name: "/nix/store/a-${name}";
  text_packages = cymenixos.packages // {
    writeText = _: text: text;
    writeShellApplication = application: application.text;
    buildEnv = environment: store_path environment.name;
    glibc_loader = {
      out = store_path "glibc-loader";
      bin = store_path "glibc-loader-bin";
    };
    iana-etc = store_path "iana-etc";
    util-linux = store_path "util-linux";
    cymenixos = store_path "cymenixos";
  };
  text_linux = cymenixos.linux // {
    rescue_shell.program = store_path "rescue-shell";
  };
  text_plan_file.executable = _: toJSON;
  text_adapter = import ../. {
    cymenixos = cymenixos // {
      packages = text_packages;
      linux = text_linux;
      plan_file = text_plan_file;
    };
  };
  userland = {
    shell = {
      program = "/nix/store/a-shell/bin/sh";
      login.paths = [ "/bin/sh" ];
      refusal = "/nix/store/a-shell/bin/nologin";
    };
    packages = [ ];
    privileged_programs = [ ];
    commands = {
      memory_mount = process.invocation "/nix/store/a-mount/bin/mount" [ ];
      directory_creation = process.invocation "/nix/store/a-mkdir/bin/mk" [ ];
      marker = process.invocation "/nix/store/a-true/bin/true" [ ];
    };
  };
  kernel = {
    image = "/boot/kernel";
    parameters = [ "console=ttyS0" ];
  };
  initramfs = {
    image = "/boot/initramfs";
    modules = "/boot/modules";
  };
  bootloader = {
    menu = { };
    files = [ ];
  };
  contribution_record = value: {
    path = [ "contributor" ];
    inherit value;
  };
  implementation_outcome =
    stated_adapter: bootloader_choice: contributions:
    stated_adapter.implementation {
      node = {
        programs = [ ];
        configuration_files = [ ];
      };
      settings = { };
      dependencies = {
        inherit kernel initramfs;
        init.program = "/init";
        inherit userland;
        bootloader = bootloader_choice;
      };
      inherit contributions;
      contribution_records = map contribution_record contributions;
    };
  outcome = implementation_outcome adapter;
  text_outcome = implementation_outcome text_adapter;
  contributed = [
    {
      accounts = [
        {
          name = "alice";
          home = "/home/alice";
          shell = "/bin/zsh";
          identifier = 1000;
        }
      ];
      groups = [ "audio" ];
      session_variables = [
        {
          name = "EDITOR";
          value = "vi";
        }
      ];
    }
    {
      groups = [ "audio" ];
      host_names = {
        sources = [ "mdns" ];
        tables = [ "/etc/hosts.d/machine" ];
      };
    }
  ];
  without_bootloader = outcome null [ ];
  with_bootloader = outcome bootloader [ ];
  entry_names = result: map (entry: entry.name) result.interface.entries;
  managed_entry =
    contributions: path:
    let
      result = text_outcome null contributions;
      configuration_presence = entry: entry.name == "configuration.json";
      configuration = head (filter configuration_presence result.interface.entries);
      managed_entries = fromJSON configuration.path;
      path_presence = entry: entry.path == path;
    in
    head (filter path_presence managed_entries);
  plan_steps =
    result: plan_name:
    let
      plan_presence = entry: entry.name == plan_name;
      plan = head (filter plan_presence result.interface.entries);
    in
    (fromJSON plan.path).steps;
  activation_steps = plan_steps (text_outcome null [ ]) "activation";
  archive_step =
    process.program_step "early_archive" "/nix/store/a-writer/bin/writer"
      [ "" ]
      [ "activation" ];
  boot_contribution.steps.boot = [ archive_step ];
  boot_steps = plan_steps (text_outcome bootloader [ boot_contribution ]) "boot";
  step_order = step: {
    inherit (step) name;
    predecessors = step.predecessors or [ ];
  };
  mount_summary = step: {
    inherit (step) name;
    target =
      (elemAt step.invocation.arguments (length step.invocation.arguments - 1)).text;
    predecessors = step.predecessors or [ ];
  };
  memory_mount_presence =
    step:
    elem step.name [
      "shared_memory_directory"
      "shared_memory"
    ];
  terminal_mount_presence =
    step:
    elem step.name [
      "terminal_directory"
      "pseudo_terminals"
    ];
  session_program_text =
    contributions:
    let
      inherit (cymenixos.linux.paths) graphical_session_program;
      session_entry = managed_entry contributions graphical_session_program;
    in
    session_entry.target;
  profile_text = (managed_entry [ ] "/etc/profile").source;
  start_program = "/nix/store/a-start/bin/start";
  start_line_presence =
    text: match "(.*\n)?\"${start_program}\" &\nwait\n.*" text != null;
in
[
  {
    name = "the activation creates /dev/shm and mounts the shared memory there in memory";
    outcome = map mount_summary (filter memory_mount_presence activation_steps);
    expectation = [
      {
        name = "shared_memory_directory";
        target = "/dev/shm";
        predecessors = [ ];
      }
      {
        name = "shared_memory";
        target = "/dev/shm";
        predecessors = [ "shared_memory_directory" ];
      }
    ];
  }
  {
    name = "the activation creates /dev/pts and mounts the pseudo terminals of devpts there";
    outcome = map mount_summary (filter terminal_mount_presence activation_steps);
    expectation = [
      {
        name = "terminal_directory";
        target = "/dev/pts";
        predecessors = [ ];
      }
      {
        name = "pseudo_terminals";
        target = "/dev/pts";
        predecessors = [ "terminal_directory" ];
      }
    ];
  }
  {
    name = "the hierarchy mounts the crash records of the firmware after the runtime";
    outcome = map mount_summary (
      filter (step: step.name == "crash_records") activation_steps
    );
    expectation = [
      {
        name = "crash_records";
        target = "/sys/fs/pstore";
        predecessors = [ "runtime" ];
      }
    ];
  }
  {
    name = "the hierarchy mounts securityfs after the runtime";
    outcome = map mount_summary (
      filter (step: step.name == "security_records") activation_steps
    );
    expectation = [
      {
        name = "security_records";
        target = "/sys/kernel/security";
        predecessors = [ "runtime" ];
      }
    ];
  }
  {
    name =
      "the hierarchy mounts efivarfs after the activation, which places the modules of the kernel,"
      + " where the firmware offers it, so a start writes the entries of the firmware";
    outcome = map mount_summary (
      filter (step: step.name == "firmware_variables") activation_steps
    );
    expectation = [
      {
        name = "firmware_variables";
        target = "/sys/firmware/efi/efivars";
        predecessors = [ "activation" ];
      }
    ];
  }
  {
    name = "the hierarchy adapter receives no contribution";
    outcome = adapter.receivers;
    expectation = [ ];
  }
  {
    name = "a generation without a bootloader has eight entries";
    outcome = entry_names without_bootloader;
    expectation = [
      "activation"
      "switch"
      "kernel"
      "initramfs"
      "initramfs_modules"
      "configuration.json"
      "accounts.json"
      "groups.json"
    ];
  }
  {
    name = "a generation with a bootloader has the boot record as well";
    outcome = entry_names with_bootloader;
    expectation = [
      "activation"
      "switch"
      "kernel"
      "initramfs"
      "initramfs_modules"
      "configuration.json"
      "accounts.json"
      "groups.json"
      "boot.json"
      "boot"
      "signature"
    ];
  }
  {
    name = "the plan boot follows every step of the boot after its marked points";
    outcome = map step_order boot_steps;
    expectation = [
      {
        name = "runtime";
        predecessors = [ ];
      }
      {
        name = "activation";
        predecessors = [ "runtime" ];
      }
      {
        name = "early_archive";
        predecessors = [ "activation" ];
      }
    ];
  }
  {
    name = "the interface hands the image of the kernel on";
    outcome = without_bootloader.interface.kernel;
    expectation = "/boot/kernel";
  }
  {
    name = "the interface hands the image of the initramfs on";
    outcome = without_bootloader.interface.initramfs;
    expectation = "/boot/initramfs";
  }
  {
    name = "the interface hands the parameters of the kernel on";
    outcome = without_bootloader.interface.parameters;
    expectation = [ "console=ttyS0" ];
  }
  {
    name = "contributed accounts, groups and variables keep the entries";
    outcome = entry_names (outcome null contributed);
    expectation = entry_names without_bootloader;
  }
  {
    name = "the program of the graphical session does nothing without a contribution";
    outcome = start_line_presence (session_program_text [ ]);
    expectation = false;
  }
  {
    name = "the program of the graphical session runs every contributed program";
    outcome = start_line_presence (session_program_text [
      { graphical_session_programs = [ start_program ]; }
    ]);
    expectation = true;
  }
  {
    name =
      "the profile reads the variables of the current home "
      + "only where the account owns its home";
    outcome = profile_text;
    expectation = ''
      export PATH="/usr/local/bin:/usr/bin"
      if [ -O "$HOME" ] && [ -r "$HOME/.local/state/cymenixos/home/environment" ]; then
        . "$HOME/.local/state/cymenixos/home/environment"
      fi
    '';
  }
  {
    name = "the activation mounts a mount point of the start after every mount point above it";
    outcome =
      let
        mount_step =
          mount_point:
          process.step "mount ${mount_point}"
            (process.invocation "/nix/store/a-mount/bin/mount" [ mount_point ])
            {
              predecessors = [ "activation" ];
            };
        mount_contribution.steps.start = [
          (mount_step "/boot/efi")
          (mount_step "/boot")
        ];
        steps = plan_steps (text_outcome null [ mount_contribution ]) "activation";
        mount_presence =
          step:
          elem step.name [
            "mount /boot/efi"
            "mount /boot"
          ];
      in
      map step_order (filter mount_presence steps);
    expectation = [
      {
        name = "mount /boot/efi";
        predecessors = [
          "activation"
          "mount /boot"
        ];
      }
      {
        name = "mount /boot";
        predecessors = [ "activation" ];
      }
    ];
  }
]
