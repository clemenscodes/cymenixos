{ cymenixos, platform }:
let
  inherit (cymenixos)
    contribution
    filling
    packages
    type
    ;
  inherit (builtins)
    concatStringsSep
    elemAt
    match
    readFile
    replaceStrings
    ;
  inherit (packages) writeText;
  inherit (packages.lib) getExe;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture) instance program_names entry_paths;
  key = "development.assistants.adapters.codex";
  port_node = cymenixos.tree.nodes."flavors/applications/development/assistants";
  adapter = port_node.adapters.codex;
  stub_package =
    name:
    derivation {
      inherit name;
      system = "x86_64-linux";
      builder = "/bin/sh";
    };
  announcement_package = packages.emptyDirectory;
  announcement = {
    package = announcement_package;
    directory = ".config/claude/hooks/peon-ping";
  };
  role_instance =
    node:
    instance {
      applications.development.assistants = {
        adapter = [ "codex" ];
      }
      // node;
      inherit key;
    };
  assistant_instance = settings: role_instance { adapters.codex = settings; };
  instructed_instance = role_instance { instructions = "Be brief."; };
  plain_instance = assistant_instance { };
  announced_instance = assistant_instance { inherit announcement; };
  file_source =
    path: settings:
    fixture.file_source ".config/codex/${path}" (assistant_instance settings)
    .contributions;
  text_source = name: text: "${writeText name text}";
  base_text = "";
  behaviour = {
    model = "gpt-5.5-codex";
    reasoning.effort = "xhigh";
    permissions = {
      approval = "never";
      sandbox = "full_access";
    };
  };
  behaviour_text = concatStringsSep "\n" [
    ''approval_policy = "never"''
    ''model = "gpt-5.5-codex"''
    ''model_reasoning_effort = "xhigh"''
    ''sandbox_mode = "danger-full-access"''
    ""
  ];
  notification_template = readFile ../foreign_code/notification.toml;
  announced_programs = contribution.values [
    "programs"
  ] announced_instance.contributions;
  notification_program = getExe (elemAt announced_programs 1);
  announced_text =
    base_text
    +
      replaceStrings [ "@notification_program@" ] [ notification_program ]
        notification_template;
  table_template = readFile ../foreign_code/project.toml;
  notification_pattern = "notify = [[]\"[^\"]*/bin/peon-codex-adapter\"[]]";
  table_pattern = "\\[projects.\"/home/alice/project\"]\ntrust_level = \"trusted\"";
  trusted_text =
    base_text
    + readFile ../foreign_code/projects.toml
    + replaceStrings [ "@project@" ] [ project ] table_template;
  text_presence = pattern: text: match "(.*\n)?${pattern}(\n.*)?" text != null;
  settings_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
  filled_settings = filling {
    type = adapter.settings;
    value = { };
  };
  project = "/home/alice/project";
  variable_name = variable: variable.name;
  session_variables = contribution.values [
    "session"
    "variables"
  ] plain_instance.contributions;
  variable_names = map variable_name session_variables;
  persistent_directories = contribution.values [
    "persistence"
    "directories"
  ] plain_instance.contributions;
  stub_server = stub_package "codex-acp";
  server_instance = assistant_instance { agent_server.package = stub_server; };
  inherit (server_instance.interface) agent_server;
  executable_pattern = ".*-codex/bin/codex";
  interface_text = readFile ../foreign_code/interface.toml;
  notification_dependencies = notifications: {
    theme = null;
    inherit notifications;
  };
  configuration_outcome =
    node_value: notifications:
    fixture.file_source ".config/codex/config.toml" (
      fixture.implementation_values (
        adapter.implementation {
          node = filling {
            type = port_node.port.settings;
            value = node_value;
          };
          settings = filling {
            type = adapter.settings;
            value = { };
          };
          entries.user = "alice";
          dependencies = notification_dependencies notifications;
        }
      )
    );
  notification_service.sender = "/bin/notify-send";
  server_executable = agent_server.environment.CODEX_PATH;
in
[
  {
    name = "a flavor with codex assembles without an error";
    outcome = plain_instance.errors;
    expectation = [ ];
  }
  {
    name = "codex is a program of the person";
    outcome = program_names plain_instance.contributions;
    expectation = [ "codex" ];
  }
  {
    name = "an announcement adds the program that announces the events";
    outcome = program_names announced_instance.contributions;
    expectation = [
      "codex"
      "peon-codex-adapter"
    ];
  }
  {
    name = "codex places its configuration and its skill, and no instructions by default";
    outcome = entry_paths "files" plain_instance.contributions;
    expectation = [
      ".config/codex/config.toml"
      ".config/codex/skills/karpathy/SKILL.md"
    ];
  }
  {
    name = "codex names its directory in every session";
    outcome = variable_names;
    expectation = [ "CODEX_HOME" ];
  }
  {
    name = "codex names its directory by its path in the home of its user";
    outcome = session_variables;
    expectation = [
      {
        name = "CODEX_HOME";
        value = "/home/alice/.config/codex";
        separator = null;
      }
    ];
  }
  {
    name = "the directory of codex persists across a boot";
    outcome = persistent_directories;
    expectation = [ ".config/codex" ];
  }
  {
    name = "an announcement notifies through its program";
    outcome = {
      source = file_source "config.toml" { inherit announcement; };
      notification = text_presence notification_pattern announced_text;
    };
    expectation = {
      source = text_source "config.toml" announced_text;
      notification = true;
    };
  }
  {
    name = "a trusted project is a table of its own with its trust level";
    outcome = {
      source = file_source "config.toml" { trusted_projects = [ project ]; };
      table = text_presence table_pattern trusted_text;
    };
    expectation = {
      source = text_source "config.toml" trusted_text;
      table = true;
    };
  }
  {
    name = "the instructions of the role are the file AGENTS.md";
    outcome = fixture.file_source ".config/codex/AGENTS.md" instructed_instance.contributions;
    expectation = text_source "AGENTS.md" "Be brief.";
  }
  {
    name = "codex trusts no project and announces nothing by default";
    outcome = { inherit (filled_settings) trusted_projects announcement; };
    expectation = {
      trusted_projects = [ ];
      announcement = null;
    };
  }
  {
    name = "codex leaves the model, the reasoning and the permissions to itself";
    outcome = file_source "config.toml" { };
    expectation = text_source "config.toml" "";
  }
  {
    name = "a declared model, reasoning and permissions reach the configuration";
    outcome = file_source "config.toml" behaviour;
    expectation = text_source "config.toml" behaviour_text;
  }
  {
    name = "the sandbox of codex is one Codex knows";
    outcome = settings_errors { permissions.sandbox = "danger-full-access"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a trusted project of codex is a text, never a number";
    outcome = settings_errors { trusted_projects = [ 7 ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an announcement without its directory misses a field";
    outcome = settings_errors { announcement.package = announcement_package; };
    expectation = [ "field_absence" ];
  }
  {
    name = "codex serves the agent client protocol with codex-acp";
    outcome = filled_settings.agent_server.package.pname;
    expectation = "codex-acp";
  }
  {
    name = "the agent server of codex runs the program codex of the person";
    outcome = {
      inherit (server_instance) errors;
      inherit (agent_server) program arguments;
      executable = match executable_pattern server_executable != null;
    };
    expectation = {
      errors = [ ];
      program = "${stub_server}/bin/codex-acp";
      arguments = [ ];
      executable = true;
    };
  }
  {
    name = "codex turns on its notifications where the flavor serves them";
    outcome = configuration_outcome { } notification_service;
    expectation = text_source "config.toml" interface_text;
  }
  {
    name = "codex keeps its notifications off without the port or with the opt-out";
    outcome = [
      (configuration_outcome { } null)
      (configuration_outcome { notifications = "presence"; } null)
      (configuration_outcome { notifications = "absence"; } notification_service)
    ];
    expectation = [
      (text_source "config.toml" base_text)
      (text_source "config.toml" base_text)
      (text_source "config.toml" base_text)
    ];
  }
]
