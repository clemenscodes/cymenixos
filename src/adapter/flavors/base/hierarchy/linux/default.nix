{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    filter
    removeAttrs
    toJSON
    ;
  inherit (cymenixos)
    adapter
    contribution
    plan_file
    ports
    process
    ;
  inherit (cymenixos.packages)
    concatText
    glibc_loader
    kmod
    lib
    util-linux
    writeShellApplication
    writeText
    ;
  inherit (lib)
    concatMapStrings
    optional
    optionalAttrs
    optionals
    unique
    ;
  inherit (process) program_step;
  inherit (contribution) values;
  standard_hierarchy = import ./standard_hierarchy { inherit cymenixos; };
  control_group_invocation = process.invocation "${util-linux}/bin/mount" [
    "--types"
    "cgroup2"
    "none"
    "/sys/fs/cgroup"
  ];
  control_group_step = process.step "control_groups" control_group_invocation {
    predecessors = [ "runtime" ];
  };
  crash_record_invocation = process.invocation "${util-linux}/bin/mount" [
    "--types"
    "pstore"
    "pstore"
    "/sys/fs/pstore"
  ];
  crash_record_step = process.step "crash_records" crash_record_invocation {
    predecessors = [ "runtime" ];
  };
  security_record_invocation = process.invocation "${util-linux}/bin/mount" [
    "--types"
    "securityfs"
    "securityfs"
    "/sys/kernel/security"
  ];
  security_record_step =
    process.step "security_records" security_record_invocation
      {
        predecessors = [ "runtime" ];
      };
  firmware_variable_program = writeShellApplication {
    name = "firmware-variables";
    runtimeInputs = [
      kmod
      util-linux
    ];
    text = ''
      variable_directory="$1"
      if [ ! -d "''${variable_directory%/*}" ]; then
        exit 0
      fi
      if mountpoint --quiet "$variable_directory"; then
        exit 0
      fi
      modprobe efivarfs
      mount --types efivarfs efivarfs "$variable_directory"
    '';
  };
  firmware_variable_step =
    program_step "firmware_variables"
      "${firmware_variable_program}/bin/firmware-variables"
      [ "/sys/firmware/efi/efivars" ]
      [ "activation" ];
  terminal_mount_invocation = process.invocation "${util-linux}/bin/mount" [
    "--types"
    "devpts"
    "--options"
    "mode=0620,ptmxmode=0666"
    "devpts"
    "/dev/pts"
  ];
  terminal_mount_step =
    process.step "pseudo_terminals" terminal_mount_invocation
      {
        predecessors = [ "terminal_directory" ];
      };
  system_programs = import ./system_programs { inherit cymenixos; };
  name_service_switch_text = import ./name_service_switch { inherit unique; };
  operand_invocation =
    command: operands:
    command
    // {
      arguments = command.arguments ++ map process.argument.text operands;
    };
  configuration_file = path: source: {
    inherit path;
    source = "${source}";
  };
  directory_entry = mode: path: {
    inherit path mode;
    kind = "directory";
  };
  link_entry = link: {
    inherit (link) path target;
    kind = "link";
  };
  file_entry =
    default_mode: file:
    {
      inherit (file) path source;
      mode = file.mode or default_mode;
      kind = "file";
    }
    // optionalAttrs ((file.capabilities or null) != null) {
      inherit (file) capabilities;
    };
  present_attributes =
    record:
    let
      absence = name: record.${name} == null;
      absent_names = filter absence (attrNames record);
    in
    removeAttrs record absent_names;
  service_account_record = refusal: service_account: {
    inherit (service_account) name home groups;
    shell = refusal;
    service = true;
  };
  privileged_entry = file_entry "4755";
  group_record = name: { inherit name; };
  membership_group = membership: membership.group;
  shell_line = path: "${path}\n";
  program_line = program: "\"${program}\" &\n";
  graphical_session_name = baseNameOf cymenixos.linux.paths.graphical_session_program;
  graphical_session =
    programs:
    writeShellApplication {
      name = graphical_session_name;
      text = concatMapStrings program_line programs + "wait\n";
    };
  generation_entry = name: path: {
    inherit name;
    path = "${path}";
  };
in
adapter {
  port = ports.flavors.base.hierarchy;
  name = "linux";
  implementation =
    {
      node,
      dependencies,
      contributions,
      contribution_records,
      ...
    }@implementation_arguments:
    let
      inherit (implementation_arguments.entries) flavor;
      inherit (dependencies) userland;
      inherit (userland) commands shell;
      marker_step =
        name: predecessors:
        let
          order = { inherit predecessors; };
        in
        process.step name commands.marker order;
      accounts = values [ "accounts" ] contributions;
      contributed_sources = values [ "host_names" "sources" ] contributions;
      host_tables = values [ "host_names" "tables" ] contributions;
      host_table = concatText "hosts" host_tables;
      host_table_files = optional (host_tables != [ ]) (
        configuration_file "/etc/hosts" host_table
      );
      name_service_switch = writeText "nsswitch.conf" (
        name_service_switch_text contributed_sources
      );
      account_shells = map (account: account.shell) accounts;
      shells = unique (shell.login.paths ++ account_shells);
      login_shells = writeText "shells" (concatMapStrings shell_line shells);
      variable_record = contribution_record: {
        inherit (contribution_record) path;
        variables = contribution_record.value.session_variables or [ ];
      };
      environment_value = cymenixos.linux.session_environment (
        map variable_record contribution_records
      );
      environment_line = name: "${name}=${environment_value.variables.${name}}\n";
      session_variable_names = attrNames environment_value.variables;
      session_lines = concatMapStrings environment_line session_variable_names;
      session_environment = writeText "environment" session_lines;
      home_environment = "$HOME/${cymenixos.linux.paths.home_environment}";
      shell_profile = writeText "profile" ''
        export PATH="/usr/local/bin:/usr/bin"
        if [ -O "$HOME" ] && [ -r "${home_environment}" ]; then
          . "${home_environment}"
        fi
      '';
      library_configuration = writeText "ld.so.conf" ''
        /usr/lib
        /usr/local/lib
      '';
      stated_programs =
        standard_hierarchy.programs
        ++ userland.packages
        ++ node.programs
        ++ [ cymenixos.packages.cymenixos_command ];
      programs = system_programs {
        paths = stated_programs ++ values [ "programs" ] contributions;
        outputs = unique (values [ "package_outputs" ] contributions);
        caches = values [ "program_caches" ] contributions;
        directories = standard_hierarchy.program_directories;
      };
      mirror_entry = directory: {
        path = "/usr/${directory}";
        source = "${programs}/${directory}";
        kind = "mirror";
      };
      configuration_files = [
        (configuration_file "/etc/nsswitch.conf" name_service_switch)
        (configuration_file "/etc/ld.so.conf" library_configuration)
        (configuration_file "/etc/profile" shell_profile)
        (configuration_file "/etc/shells" login_shells)
        (configuration_file "/etc/environment" session_environment)
      ]
      ++ standard_hierarchy.data_files
      ++ standard_hierarchy.release_files
      ++ node.configuration_files
      ++ host_table_files
      ++ values [ "configuration_files" ] contributions;
      contributed_directory =
        directory: directory_entry directory.mode directory.path;
      shell_link = {
        path = "/usr/bin/sh";
        target = shell.program;
      };
      session_programs = values [ "graphical_session_programs" ] contributions;
      session_program = graphical_session session_programs;
      session_link = {
        path = cymenixos.linux.paths.graphical_session_program;
        target = "${session_program}/bin/${graphical_session_name}";
      };
      contributed_links = values [ "links" ] contributions;
      links =
        standard_hierarchy.links
        ++ [
          shell_link
          session_link
        ]
        ++ contributed_links;
      privileged_contributions = values [ "privileged_programs" ] contributions;
      entries =
        map (directory_entry "0755") standard_hierarchy.public_directories
        ++ [
          (directory_entry "0700" "/root")
          (directory_entry "1777" "/var/tmp")
          (directory_entry "1777" "/tmp/.X11-unix")
          (directory_entry "1777" "/tmp/.ICE-unix")
          (directory_entry "0555" "/var/empty")
        ]
        ++ map contributed_directory (values [ "directories" ] contributions)
        ++ map link_entry links
        ++ map mirror_entry standard_hierarchy.program_directories
        ++ map (file_entry "0644") configuration_files
        ++ map privileged_entry userland.privileged_programs
        ++ map privileged_entry privileged_contributions;
      service_accounts = values [ "service_accounts" ] contributions;
      service_record = service_account_record shell.refusal;
      service_account_records = map service_record service_accounts;
      account_attributes = map present_attributes accounts;
      memberships = values [ "memberships" ] contributions;
      member_record =
        record:
        let
          account_membership = membership: membership.account == record.name;
          account_memberships = filter account_membership memberships;
          member_groups = map membership_group account_memberships;
        in
        record // { groups = unique (record.groups ++ member_groups); };
      stated_records = account_attributes ++ service_account_records;
      account_records = map member_record stated_records;
      start_steps = cymenixos.storage.mount_order (
        values [ "steps" "start" ] contributions
      );
      preparation_steps = values [ "steps" "preparation" ] contributions;
      ldconfig = "${glibc_loader.bin}/bin/ldconfig";
      library_cache_arguments = [
        "-f"
        "/etc/ld.so.conf"
        "-C"
        "/etc/ld.so.cache"
      ];
      library_cache_step =
        program_step "library_cache" ldconfig library_cache_arguments
          [ "activation" ];
      inherit (commands) directory_creation;
      lock_invocation = operand_invocation directory_creation [ "/run/lock" ];
      lock_directory_step = process.step "lock_directory" lock_invocation {
        predecessors = [ "runtime" ];
      };
      transition_steps = [
        lock_directory_step
        library_cache_step
      ]
      ++ values [ "steps" "transition" ] contributions;
      activation_invocation = {
        program = "${cymenixos.packages.cymenixos}/bin/cymenixos";
        arguments = [
          (process.argument.text "activate")
          (process.argument.kernel_parameter "init")
        ];
      };
      activation_step = process.step "activation" activation_invocation {
        predecessors = [ "runtime" ] ++ map (step: step.name) preparation_steps;
      };
      mount_step =
        name: mount_point: predecessors:
        let
          invocation = operand_invocation commands.memory_mount [ mount_point ];
        in
        process.step name invocation { inherit predecessors; };
      temporary_directory_step = process.step "temporary_directory" (
        operand_invocation
          directory_creation
          [ "/tmp" ]
      ) { };
      terminal_directory_step = process.step "terminal_directory" (operand_invocation
        directory_creation
        [ "/dev/pts" ]
      ) { };
      shared_memory_directory_step = process.step "shared_memory_directory" (
        operand_invocation
          directory_creation
          [ "/dev/shm" ]
      ) { };
      contributed_completion = values [ "steps" "completion" ] contributions;
      completed_steps =
        steps:
        let
          step_names = map (step: step.name) steps;
          completion_step =
            step: step // { predecessors = step.predecessors ++ step_names; };
        in
        steps ++ map completion_step contributed_completion;
      activation = plan_file.executable "activation" {
        steps = completed_steps (
          [
            (mount_step "runtime" "/run" [ ])
            temporary_directory_step
            (mount_step "temporary_files" "/tmp" [ "temporary_directory" ])
            shared_memory_directory_step
            (mount_step "shared_memory" "/dev/shm" [ "shared_memory_directory" ])
            terminal_directory_step
            terminal_mount_step
            control_group_step
            crash_record_step
            security_record_step
            firmware_variable_step
            activation_step
          ]
          ++ preparation_steps
          ++ start_steps
          ++ transition_steps
        );
        handoff = process.invocation dependencies.init.program [ ];
        rescue = process.invocation cymenixos.linux.rescue_shell.program [ ];
      };
      boot_steps = values [ "steps" "boot" ] contributions;
      provisioning_steps = values [ "steps" "provisioning" ] contributions;
      provisioning_names = map (step: step.name) provisioning_steps;
      boot = plan_file.executable "boot" {
        steps = [
          (marker_step "runtime" [ ])
        ]
        ++ provisioning_steps
        ++ [
          (marker_step "activation" ([ "runtime" ] ++ provisioning_names))
        ]
        ++ boot_steps;
      };
      signature_steps = values [ "steps" "signature" ] contributions;
      signature = plan_file.executable "signature" {
        steps = [
          (marker_step "runtime" [ ])
          (marker_step "activation" [ "runtime" ])
        ]
        ++ signature_steps;
      };
      switch = plan_file.executable "switch" {
        steps = completed_steps (
          [
            (marker_step "runtime" [ ])
            (marker_step "activation" [ "runtime" ])
          ]
          ++ preparation_steps
          ++ transition_steps
        );
      };
      group_names = unique (values [ "groups" ] contributions);
      group_records = map group_record group_names;
      inherit (dependencies) bootloader;
      boot_record = {
        kernel = dependencies.kernel.image;
        initramfs = dependencies.initramfs.image;
        inherit (dependencies.kernel) parameters;
        inherit (bootloader) menu files;
        firmware_selection = bootloader.firmware_selections.${flavor} or null;
      };
      boot_file = writeText "boot.json" (toJSON boot_record);
      bootloader_presence = bootloader != null;
      boot_entries = optionals bootloader_presence [
        (generation_entry "boot.json" boot_file)
        (generation_entry "boot" boot)
        (generation_entry "signature" signature)
      ];
      generation_entries = [
        (generation_entry "activation" activation)
        (generation_entry "switch" switch)
        (generation_entry "kernel" dependencies.kernel.image)
        (generation_entry "initramfs" dependencies.initramfs.image)
        (generation_entry "initramfs_modules" dependencies.initramfs.modules)
        (generation_entry "configuration.json" (
          writeText "configuration.json" (toJSON entries)
        ))
        (generation_entry "accounts.json" (
          writeText "accounts.json" (toJSON account_records)
        ))
        (generation_entry "groups.json" (
          writeText "groups.json" (toJSON group_records)
        ))
      ]
      ++ boot_entries;
    in
    {
      inherit (environment_value) errors;
      interface = {
        entries = generation_entries;
        inherit (dependencies.kernel) parameters;
        kernel = dependencies.kernel.image;
        initramfs = dependencies.initramfs.image;
      };
    };
}
