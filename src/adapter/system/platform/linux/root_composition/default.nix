{ cymenixos }:
let
  inherit (cymenixos.linux) field_values invocation_program;
  inherit (builtins)
    attrNames
    baseNameOf
    concatMap
    filter
    head
    length
    removeAttrs
    sort
    split
    toJSON
    ;
  inherit (cymenixos) process;
  inherit (cymenixos.packages)
    concatText
    glibc_loader
    lib
    iproute2
    nix
    util-linux
    writeShellApplication
    writeText
    ;
  inherit (lib)
    concatMapStrings
    optionalAttrs
    optionals
    optional
    unique
    ;
  standard_hierarchy = import ./standard_hierarchy { inherit cymenixos; };
  system_programs = import ./system_programs { inherit cymenixos; };
  flavor_tree = import ./flavor_tree { inherit cymenixos; };
  name_service_switch_text = import ./name_service_switch { inherit unique; };
  localhost_table = writeText "localhost" ''
    127.0.0.1 localhost
    ::1 localhost
  '';
  loopback_invocation = process.invocation "${iproute2}/bin/ip" [
    "link"
    "set"
    "dev"
    "lo"
    "up"
  ];
  system_mount =
    arguments: process.invocation "${util-linux}/bin/mount" arguments;
  control_group_invocation = system_mount [
    "--types"
    "cgroup2"
    "none"
    "/sys/fs/cgroup"
  ];
  crash_record_invocation = system_mount [
    "--types"
    "pstore"
    "pstore"
    "/sys/fs/pstore"
  ];
  security_record_invocation = system_mount [
    "--types"
    "securityfs"
    "securityfs"
    "/sys/kernel/security"
  ];
  terminal_mount_invocation = system_mount [
    "--types"
    "devpts"
    "--options"
    "mode=0620,ptmxmode=0666"
    "devpts"
    "/dev/pts"
  ];
  library_cache_invocation =
    process.invocation "${glibc_loader.bin}/bin/ldconfig"
      [
        "-f"
        "/etc/ld.so.conf"
        "-C"
        "/etc/ld.so.cache"
      ];
  start_invocation =
    process.invocation "${cymenixos.packages.cymenixos}/bin/cymenixos"
      [
        "start"
      ];
  activation_invocation = {
    program = "${cymenixos.packages.cymenixos}/bin/cymenixos";
    arguments = [
      (process.argument.text "activate")
      (process.argument.kernel_parameter "init")
    ];
    environment.PATH = "${nix}/bin";
  };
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
  mount_point_component = part: part != "" && part != [ ];
  mount_point_depth =
    mount: length (filter mount_point_component (split "/" mount.mount_point));
  enclosing_order =
    first: second: mount_point_depth first < mount_point_depth second;
  mount_invocations = mount: mount.invocations;
  init_offer_filling =
    init_offer:
    init_offer
    // {
      value = cymenixos.filling {
        type = cymenixos.linux.structures.channels.root;
        inherit (init_offer) value;
      };
    };
  root =
    {
      offers,
      init_offer ? null,
      userland,
      init_program,
      bootloader_offers,
      home_offers ? [ ],
      flavor,
    }:
    let
      home_programs = field_values [ "programs" ] (
        cymenixos.linux.offer_values home_offers
      );
      home_user_names = unique (map (offer: offer.entry_names.user) home_offers);
      user_home =
        user_name:
        cymenixos.linux.home {
          inherit user_name;
          offers = filter (offer: offer.entry_names.user == user_name) home_offers;
        };
      homes = map user_home home_user_names;
      home_entries = concatMap (home: home.entries) homes;
      home_activation_invocation =
        user_name:
        let
          inherit (user_home user_name) activation;
        in
        optionals (activation != null) [
          (process.invocation "${util-linux}/bin/setpriv" [
            "--reuid"
            user_name
            "--regid"
            user_name
            "--init-groups"
            "--reset-env"
            "${activation}"
          ])
        ];
      home_activation_invocations = concatMap home_activation_invocation home_user_names;
      bootloader =
        if bootloader_offers == [ ] then null else (head bootloader_offers).value;
      init_offers =
        if init_offer == null then [ ] else [ (init_offer_filling init_offer) ];
      every_offer = offers ++ init_offers;
      receptions = cymenixos.linux.offer_values every_offer;
      inherit (userland) commands shell;
      accounts = field_values [ "accounts" ] receptions;
      offered_sources = field_values [ "host_names" "sources" ] receptions;
      host_tables = [
        "${localhost_table}"
      ]
      ++ field_values [ "host_names" "tables" ] receptions;
      host_table = concatText "hosts" host_tables;
      host_table_files = optional (host_tables != [ ]) (
        configuration_file "/etc/hosts" host_table
      );
      name_service_switch = writeText "nsswitch.conf" (
        name_service_switch_text offered_sources
      );
      account_shells = map (account: account.shell) accounts;
      shells = unique (shell.login.paths ++ account_shells);
      login_shells = writeText "shells" (concatMapStrings shell_line shells);
      variable_record = offer: {
        inherit (offer) path;
        variables = offer.value.session_variables or [ ];
      };
      environment_value = cymenixos.linux.session_environment (
        map variable_record every_offer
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
      machine_command = cymenixos.linux.command_composition.command receptions;
      stated_programs =
        standard_hierarchy.programs ++ userland.packages ++ [ machine_command ];
      programs = system_programs {
        paths =
          stated_programs ++ field_values [ "programs" ] receptions ++ home_programs;
        outputs = unique (field_values [ "package_outputs" ] receptions);
        caches = unique (field_values [ "program_caches" ] receptions);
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
      ++ userland.configuration_files
      ++ host_table_files
      ++ field_values [ "configuration_files" ] receptions;
      offered_directory = directory: directory_entry directory.mode directory.path;
      shell_link = {
        path = "/usr/bin/sh";
        target = shell.program;
      };
      session_programs = field_values [ "graphical_session_programs" ] receptions;
      report_programs = optional (
        session_programs != [ ]
      ) cymenixos.linux.start_report.program;
      session_program = graphical_session (report_programs ++ session_programs);
      session_link = {
        path = cymenixos.linux.paths.graphical_session_program;
        target = "${session_program}/bin/${graphical_session_name}";
      };
      offered_links = field_values [ "links" ] receptions;
      links =
        standard_hierarchy.links
        ++ [
          shell_link
          session_link
        ]
        ++ offered_links;
      privileged_offers = field_values [ "privileged_programs" ] receptions;
      entries =
        map (directory_entry "0755") standard_hierarchy.public_directories
        ++ [
          (directory_entry "0700" "/root")
          (directory_entry "1777" "/var/tmp")
          (directory_entry "0555" "/var/empty")
        ]
        ++ map offered_directory (field_values [ "directories" ] receptions)
        ++ map link_entry links
        ++ map mirror_entry standard_hierarchy.program_directories
        ++ map (file_entry "0644") configuration_files
        ++ map privileged_entry userland.privileged_programs
        ++ map privileged_entry privileged_offers
        ++ home_entries;
      service_accounts = field_values [ "service_accounts" ] receptions;
      service_record = service_account_record shell.refusal;
      service_account_records = map service_record service_accounts;
      account_attributes = map present_attributes accounts;
      memberships = field_values [ "memberships" ] receptions;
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
      bootloader_phases = if bootloader == null then { } else bootloader.phases;
      phase_invocations =
        phase:
        field_values [ "phases" phase ] receptions ++ bootloader_phases.${phase} or [ ];
      mounts = sort enclosing_order (
        cymenixos.linux.absent_pools.mount_invocations every_offer
      );
      inherit (commands) directory_creation memory_mount;
      directory_invocation = path: operand_invocation directory_creation [ path ];
      memory_invocation = path: operand_invocation memory_mount [ path ];
      system_invocations = [
        (memory_invocation "/run")
        (directory_invocation "/tmp")
        (memory_invocation "/tmp")
        (directory_invocation "/dev/shm")
        (memory_invocation "/dev/shm")
        (directory_invocation "/dev/pts")
        terminal_mount_invocation
        control_group_invocation
        crash_record_invocation
        security_record_invocation
      ];
      transition_invocations = [
        (directory_invocation "/run/lock")
        loopback_invocation
        library_cache_invocation
      ]
      ++ phase_invocations "transition";
      rescue_access_invocations = phase_invocations "rescue";
      rescue_access = invocation_program.executable {
        name = "rescue-access";
        invocations = rescue_access_invocations;
      };
      rescue_program =
        if rescue_access_invocations == [ ] then
          cymenixos.linux.rescue_shell.program
        else
          cymenixos.linux.rescue_shell.accessible_program "${rescue_access}";
      rescue_invocation = process.invocation rescue_program [ ];
      activation = invocation_program.executable {
        name = "activation";
        invocations =
          system_invocations
          ++ phase_invocations "access"
          ++ phase_invocations "preparation"
          ++ [ activation_invocation ];
        handoff = start_invocation;
        rescue = rescue_invocation;
      };
      start = invocation_program.executable {
        name = "start";
        invocations =
          concatMap mount_invocations mounts
          ++ phase_invocations "start"
          ++ transition_invocations
          ++ (phase_invocations "home_activation" ++ home_activation_invocations)
          ++ phase_invocations "completion"
          ++ phase_invocations "release";
        handoff = process.invocation init_program [ ];
        rescue = rescue_invocation;
      };
      switch = invocation_program.executable {
        name = "switch";
        invocations =
          phase_invocations "preparation"
          ++ transition_invocations
          ++ (phase_invocations "home_activation" ++ home_activation_invocations)
          ++ phase_invocations "completion";
      };
      boot = invocation_program.executable {
        name = "boot";
        invocations = phase_invocations "provisioning" ++ phase_invocations "boot";
      };
      signature = invocation_program.executable {
        name = "signature";
        invocations = phase_invocations "signature";
      };
      group_names = unique (field_values [ "groups" ] receptions);
      group_records = map group_record group_names;
      configuration = writeText "configuration.json" (toJSON entries);
      boot_entries = optionals (bootloader != null) [
        (generation_entry "boot" boot)
        (generation_entry "signature" signature)
      ];
    in
    {
      inherit (environment_value) errors;
      entries = [
        (generation_entry "activation" activation)
        (generation_entry "start" start)
        (generation_entry "switch" switch)
        (generation_entry "configuration.json" configuration)
        (generation_entry "tree" (flavor_tree {
          inherit configuration;
          inherit flavor;
        }))
        (generation_entry "accounts.json" (
          writeText "accounts.json" (toJSON account_records)
        ))
        (generation_entry "groups.json" (
          writeText "groups.json" (toJSON group_records)
        ))
      ]
      ++ boot_entries;
    };
in
{
  inherit root;
}
