{ cymenixos, ... }:
let
  inherit (cymenixos)
    account_home
    adapter
    packages
    ports
    process
    structure
    type
    ;
  inherit (builtins)
    attrNames
    concatStringsSep
    readFile
    replaceStrings
    toJSON
    ;
  inherit (packages)
    bashInteractive
    lib
    writeShellApplication
    writeText
    ;
  inherit (lib)
    concatMapStrings
    filterAttrs
    getExe
    mapAttrsToList
    optional
    optionalString
    ;
  inherit (structure) field list_field option_field;
  configuration_directory = ".config/codex";
  notification_template = readFile ./foreign_code/notification.toml;
  interface_text = readFile ./foreign_code/interface.toml;
  projects_text = readFile ./foreign_code/projects.toml;
  table_template = readFile ./foreign_code/project.toml;
  wrapper_template = readFile ./foreign_code/codex.sh;
  announcement_template = readFile ./foreign_code/peon-codex-adapter.sh;
  skill_file = ./foreign_code/karpathy/SKILL.md;
  announcement = structure "codex announcement" {
    package = field type.derivation { };
    directory = field type.text { };
  };
  agent_server = structure "codex agent server" {
    package = field type.derivation { default = packages.codex-acp; };
  };
  approvals = {
    untrusted_command = "untrusted";
    request = "on-request";
    failure = "on-failure";
  };
  sandboxes = {
    read_only = "read-only";
    workspace_write = "workspace-write";
    full_access = "danger-full-access";
  };
  efforts = [
    "minimal"
    "low"
    "medium"
    "high"
    "xhigh"
  ];
  permissions = structure "codex permissions" {
    approval = field (type.option (type.enumeration (attrNames approvals))) {
      default = "request";
    };
    sandbox = option_field (type.enumeration (attrNames sandboxes));
  };
  reasoning = structure "codex reasoning" {
    effort = option_field (type.enumeration efforts);
  };
  enumerated_value = values: name: if name == null then null else values.${name};
  approval_value =
    approval: if approval == null then "never" else approvals.${approval};
  value_presence = _: value: value != null;
  key_line = key: value: "${key} = ${toJSON value}\n";
  key_text = entries: concatStringsSep "" (mapAttrsToList key_line entries);
  project_table = path: replaceStrings [ "@project@" ] [ path ] table_template;
  home_variable = home: {
    name = "CODEX_HOME";
    value = "${home}/${configuration_directory}";
  };
  configuration_file = cymenixos.generation.directory_file configuration_directory;
  announcement_program =
    stated_announcement:
    writeShellApplication {
      name = "peon-codex-adapter";
      text =
        replaceStrings
          [ "@directory@" "@program@" ]
          [
            stated_announcement.directory
            "${stated_announcement.package}/bin/peon-codex-adapter"
          ]
          announcement_template;
    };
  notification_text =
    program:
    replaceStrings
      [ "@notification_program@" ]
      [
        (getExe program)
      ]
      notification_template;
in
adapter {
  port = ports.flavors.applications.development.assistants;
  name = "codex";
  realizations = [ "home" ];
  kernel_interfaces = [ "linux" ];
  dependencies = {
    notifications = type.option (
      type.adapter ports.flavors.session.desktop.notifications
    );
  };
  settings = structure "codex" {
    notifications = option_field type.boolean;
    package = field type.derivation { default = packages.codex; };
    announcement = field (type.option announcement) { default = null; };
    agent_server = field agent_server { default = { }; };
    trusted_projects = list_field type.text;
    model = option_field type.text;
    reasoning = field reasoning { default = { }; };
    permissions = field permissions { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      entries,
      dependencies,
      ...
    }:
    let
      inherit (settings) package trusted_projects;
      notification_presence =
        (settings.notifications == null || settings.notifications)
        && dependencies.notifications != null;
      interface_section = optionalString notification_presence interface_text;
      home = account_home entries.user;
      announcement_presence = settings.announcement != null;
      notifier = announcement_program settings.announcement;
      notification_programs = optional announcement_presence notifier;
      notification_section = optionalString announcement_presence (
        notification_text notifier
      );
      project_tables = optionalString (trusted_projects != [ ]) (
        projects_text + concatMapStrings project_table trusted_projects
      );
      behaviour_entries = filterAttrs value_presence {
        inherit (settings) model;
        model_reasoning_effort = settings.reasoning.effort;
        approval_policy = approval_value settings.permissions.approval;
        sandbox_mode = enumerated_value sandboxes settings.permissions.sandbox;
      };
      behaviour_text = key_text behaviour_entries;
      configuration_text = concatStringsSep "" [
        behaviour_text
        notification_section
        interface_section
        project_tables
      ];
      configuration = writeText "config.toml" configuration_text;
      wrapper_text =
        replaceStrings
          [ "@shell@" "@codex@" ]
          [
            "${bashInteractive}/bin/bash"
            "${package}/bin/codex"
          ]
          wrapper_template;
      codex_program = writeShellApplication {
        name = "codex";
        text = wrapper_text;
      };
      server_program = "${settings.agent_server.package}/bin/codex-acp";
      server_invocation = process.invocation server_program [ ] // {
        environment.CODEX_PATH = getExe codex_program;
      };
      instructions_file = writeText "AGENTS.md" node.instructions;
      instructions_files = optional (node.instructions != null) (
        configuration_file "AGENTS.md" "${instructions_file}"
      );
    in
    {
      interface.agent_server = server_invocation;
      interface.realization = {
        home = [
          {
            programs = [ codex_program ] ++ notification_programs;
            files = [
              (configuration_file "config.toml" "${configuration}")
              (configuration_file "skills/karpathy/SKILL.md" "${skill_file}")
            ]
            ++ instructions_files;
            session.variables = [ (home_variable home) ];
            persistence.directories = [ configuration_directory ];
          }
        ];
      };
    };
}
