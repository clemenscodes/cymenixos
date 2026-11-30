{
  core,
  platform,
  ports,
  packages,
  plan_file,
  transition_program,
  ...
}:
let
  inherit (builtins)
    attrNames
    filter
    removeAttrs
    toJSON
    ;
  inherit (packages)
    concatText
    glibc_loader
    lib
    util-linux
    writeText
    ;
  inherit (lib)
    concatMapStrings
    optional
    optionalAttrs
    unique
    ;
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
  inherit (process) program_step;
  inherit (contribution) values;
  standard_hierarchy = import ./standard_hierarchy { inherit packages; };
  control_group_invocation = process.invocation "${util-linux}/bin/mount" [
    "--types"
    "cgroup2"
    "none"
    "/sys/fs/cgroup"
  ];
  control_group_step = process.step "control_groups" control_group_invocation {
    predecessors = [ "runtime" ];
  };
  system_programs = import ./system_programs { inherit packages; };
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
    }:
    let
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
      shells = unique (shell.login_paths ++ account_shells);
      login_shells = writeText "shells" (concatMapStrings shell_line shells);
      variable_record = contribution_record: {
        inherit (contribution_record) path;
        variables = contribution_record.value.session_variables or [ ];
      };
      environment_value = platform.session_environment (
        map variable_record contribution_records
      );
      environment_line = name: "${name}=${environment_value.variables.${name}}\n";
      session_variable_names = attrNames environment_value.variables;
      session_lines = concatMapStrings environment_line session_variable_names;
      session_environment = writeText "environment" session_lines;
      shell_profile = writeText "profile" ''
        export PATH="/usr/local/bin:/usr/bin"
      '';
      library_configuration = writeText "ld.so.conf" ''
        /usr/lib
        /usr/local/lib
      '';
      stated_programs =
        standard_hierarchy.programs ++ userland.packages ++ node.programs;
      programs = system_programs {
        paths = stated_programs ++ values [ "programs" ] contributions;
        outputs = unique (values [ "package_outputs" ] contributions);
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
      contributed_links = values [ "links" ] contributions;
      links = standard_hierarchy.links ++ [ shell_link ] ++ contributed_links;
      privileged_contributions = values [ "privileged_programs" ] contributions;
      entries =
        map (directory_entry "0755") standard_hierarchy.public_directories
        ++ [
          (directory_entry "0700" "/root")
          (directory_entry "1777" "/var/tmp")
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
      start_steps = values [ "steps" "start" ] contributions;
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
        program = "${transition_program}/bin/cymenixos";
        arguments = [
          (process.argument.text "activate")
          (process.argument.kernel_parameter "init")
        ];
      };
      activation_step = process.step "activation" activation_invocation {
        predecessors = [ "runtime" ] ++ map (step: step.name) preparation_steps;
      };
      mount_step =
        name: mount_point:
        let
          invocation = operand_invocation commands.memory_mount [ mount_point ];
        in
        process.step name invocation { };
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
            (mount_step "runtime" "/run")
            (mount_step "temporary_files" "/tmp")
            control_group_step
            activation_step
          ]
          ++ preparation_steps
          ++ start_steps
          ++ transition_steps
        );
        handoff = process.invocation dependencies.init.program [ ];
        rescue = process.invocation shell.program [ ];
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
      };
      boot_file = writeText "boot.json" (toJSON boot_record);
      bootloader_presence = bootloader != null;
      boot_entries = optional bootloader_presence (
        generation_entry "boot.json" boot_file
      );
      generation_entries = [
        (generation_entry "activation" activation)
        (generation_entry "switch" switch)
        (generation_entry "kernel" dependencies.kernel.image)
        (generation_entry "initramfs" dependencies.initramfs.image)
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
