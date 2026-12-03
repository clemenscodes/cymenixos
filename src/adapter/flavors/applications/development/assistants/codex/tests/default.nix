{ cymenixos, platform }:
let
  inherit (cymenixos)
    contribution
    filling
    packages
    type
    ;
  inherit (builtins) match readFile;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture) instance program_names entry_paths;
  key = "development.assistants.daily_assistant";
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
      applications.development.assistants.daily_assistant = {
        adapter = "codex";
      }
      // node;
      inherit key;
    };
  assistant_instance = settings: role_instance { adapters.codex = settings; };
  instructed_instance = role_instance { instructions = "Be brief."; };
  plain_instance = assistant_instance { };
  announced_instance = assistant_instance { inherit announcement; };
  file_text =
    path: settings:
    readFile (
      fixture.file_source ".config/codex/${path}" (assistant_instance settings)
      .contributions
    );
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
    outcome = text_presence "notify = [[]\"[^\"]*/bin/peon-codex-adapter\"[]]" (
      file_text "config.toml" { inherit announcement; }
    );
    expectation = true;
  }
  {
    name = "a trusted project is a table of its own with its trust level";
    outcome =
      text_presence "\\[projects.\"/home/alice/project\"]\ntrust_level = \"trusted\""
        (file_text "config.toml" { trusted_projects = [ project ]; });
    expectation = true;
  }
  {
    name = "the instructions of the role are the file AGENTS.md";
    outcome = readFile (
      fixture.file_source ".config/codex/AGENTS.md" instructed_instance.contributions
    );
    expectation = "Be brief.";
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
]
