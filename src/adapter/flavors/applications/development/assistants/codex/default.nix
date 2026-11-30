{
  core,
  ports,
  packages,
  account_home,
  ...
}:
let
  inherit (builtins) readFile replaceStrings;
  inherit (packages)
    bashInteractive
    lib
    writeShellApplication
    writeText
    ;
  inherit (lib)
    concatMapStrings
    getExe
    optional
    optionalString
    ;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (core) process;
  inherit (ports) preferences;
  configuration_directory = ".config/codex";
  base_text = readFile ./foreign_code/config.toml;
  notification_template = readFile ./foreign_code/notification.toml;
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
  project_table = path: replaceStrings [ "@project@" ] [ path ] table_template;
  home_variable = home: {
    name = "CODEX_HOME";
    value = "${home}/${configuration_directory}";
  };
  configuration_file = core.generation.directory_file configuration_directory;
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
  receivers = [ preferences ];
  settings = structure "codex" {
    package = field type.derivation { default = packages.codex; };
    announcement = field (type.option announcement) { default = null; };
    agent_server = field agent_server { default = { }; };
    trusted_projects = list_field type.text;
  };
  implementation =
    {
      node,
      settings,
      entries,
      ...
    }:
    let
      inherit (settings) package trusted_projects;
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
      configuration_text = base_text + notification_section + project_tables;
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
      contributions = [
        (contribution preferences {
          programs = [ codex_program ] ++ notification_programs;
          files = [
            (configuration_file "config.toml" "${configuration}")
            (configuration_file "skills/karpathy/SKILL.md" "${skill_file}")
          ]
          ++ instructions_files;
          session.variables = [ (home_variable home) ];
          persistence.directories = [ configuration_directory ];
        })
      ];
    };
}
