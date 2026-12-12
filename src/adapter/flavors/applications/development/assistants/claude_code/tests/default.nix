{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling type;
  inherit (builtins)
    elem
    filter
    length
    match
    readFile
    ;
  inherit (cymenixos.packages) writeText;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture) instance program_names entry_paths;
  key = "development.assistants.adapters.claude_code";
  port_node = cymenixos.tree.nodes."flavors/applications/development/assistants";
  adapter = port_node.adapters.claude_code;
  stub_package =
    name:
    derivation {
      inherit name;
      system = "x86_64-linux";
      builder = "/bin/sh";
    };
  announcement.package = stub_package "peon-ping";
  desktop.package = stub_package "claude-desktop";
  work_accounts.names = [ "work" ];
  role_instance =
    node:
    instance {
      applications.development.assistants = {
        adapter = [ "claude_code" ];
      }
      // node;
      inherit key;
    };
  assistant_instance =
    settings: role_instance { adapters.claude_code = settings; };
  instructed_instance = role_instance { instructions = "Be brief."; };
  plain_instance = assistant_instance { };
  multiplexer_shell = {
    adapter = "zsh";
    multiplexer.adapter = [ "herdr" ];
  };
  labelled_instance = instance {
    applications.development.assistants.adapter = [ "claude_code" ];
    flavor.session.shell = multiplexer_shell;
    inherit key;
  };
  multiplexer_instance = instance {
    applications.development.assistants.adapter = [ "claude_code" ];
    flavor.session.shell = multiplexer_shell;
    scope = "session";
    key = "shell.multiplexer.adapters.herdr";
  };
  multiplexer_key = "flavors.(flavor).session.shell.multiplexer";
  label_work = fixture.receiver_work multiplexer_key labelled_instance.records;
  label_name = stated_label: stated_label.name;
  stated_contributions = settings: (assistant_instance settings).contributions;
  stated_programs = settings: program_names (stated_contributions settings);
  stated_paths =
    name: settings:
    let
      contributions = stated_contributions settings;
    in
    entry_paths name contributions;
  skill_presence = path: match "[.]config/claude/skills/.*" path != null;
  skill_absence = path: !(skill_presence path);
  file_mode = file: { inherit (file) path mode; };
  mode_presence = file: (file.mode or "0644") != "0644";
  announced_files = contribution.values [ "files" ] (stated_contributions {
    inherit announcement;
  });
  persistent_directories =
    settings:
    contribution.values [
      "persistence"
      "directories"
    ] (stated_contributions settings);
  step_name = step: step.name;
  step_names =
    settings:
    map step_name (
      contribution.values [
        "activation"
        "steps"
      ] (stated_contributions settings)
    );
  instructions_path = ".config/claude/CLAUDE.md";
  instructions_source = fixture.file_source instructions_path instructed_instance.contributions;
  file_text = _: text: text;
  text_packages = cymenixos.packages // {
    writeText = file_text;
  };
  text_cymenixos = cymenixos // {
    packages = text_packages;
  };
  text_adapter = import ../. { cymenixos = text_cymenixos; };
  settings_path = ".config/claude/settings.json";
  settings_text =
    value:
    let
      outcome = text_adapter.implementation {
        node = filling {
          type = port_node.port.settings;
          value = { };
        };
        settings = filling {
          type = adapter.settings;
          inherit value;
        };
      };
    in
    fixture.file_source settings_path (fixture.implementation_values outcome);
  settings_value =
    pattern: settings: match ".*${pattern}.*" (settings_text settings);
  prompt_pattern = ''"skipDangerousModePermissionPrompt":(true|false)'';
  mode_pattern = ''"defaultMode":"([^"]*)"'';
  permission_document = settings: {
    skipDangerousModePermissionPrompt = settings_value prompt_pattern settings;
    defaultMode = settings_value mode_pattern settings;
  };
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
  stub_server = stub_package "claude-agent-acp";
  server_instance = assistant_instance { agent_server.package = stub_server; };
  inherit (server_instance.interface) agent_server;
  executable_pattern = ".*-claude/bin/claude";
  server_executable = agent_server.environment.CLAUDE_CODE_EXECUTABLE;
  claude_text = readFile ../foreign_code/claude.sh;
  handler_text = readFile ../foreign_code/claude-desktop-url-handler.sh;
  invocation_pattern = ".*exec \"@claude_code@\" [^\n]*--mcp-config=@servers@ \"[$]@\"\n";
  handler_pattern =
    ".*if \\[ -f \"[$]account_file\" ]; then\n"
    + "  account=[$][(]cat \"[$]account_file\"[)]\n.*";
in
[
  {
    name = "a flavor with claude_code assembles without an error";
    outcome = plain_instance.errors;
    expectation = [ ];
  }
  {
    name = "claude_code gives the base account its program";
    outcome = program_names plain_instance.contributions;
    expectation = [ "claude" ];
  }
  {
    name = "a further account of claude_code gets a program of its own";
    outcome = stated_programs { accounts = work_accounts; };
    expectation = [
      "claude"
      "claudework"
    ];
  }
  {
    name = "claude_code places thirteen skills for the base account";
    outcome = length (
      filter skill_presence (entry_paths "files" plain_instance.contributions)
    );
    expectation = 13;
  }
  {
    name = "the base account receives its settings and no instructions by default";
    outcome = filter skill_absence (
      entry_paths "files" plain_instance.contributions
    );
    expectation = [ ".config/claude/settings.json" ];
  }
  {
    name = "claude_code links nothing by default";
    outcome = entry_paths "links" plain_instance.contributions;
    expectation = [ ];
  }
  {
    name = "an announcement adds the programs of peon-ping";
    outcome = stated_programs { inherit announcement; };
    expectation = [
      "claude"
      "peon"
      "hook-handle-use"
    ];
  }
  {
    name = "an announcement places peon-ping below the hooks of the account";
    outcome = filter skill_absence (stated_paths "files" { inherit announcement; });
    expectation = [
      ".config/claude/hooks/peon-ping/peon.sh"
      ".config/claude/hooks/peon-ping/skills"
      ".config/claude/hooks/peon-ping/config.json"
      ".config/claude/settings.json"
    ];
  }
  {
    name = "the program of peon-ping is the one file with a mode of its own";
    outcome = map file_mode (filter mode_presence announced_files);
    expectation = [
      {
        path = ".config/claude/hooks/peon-ping/peon.sh";
        mode = "0755";
      }
    ];
  }
  {
    name = "an announcement links the sound packs of the base account";
    outcome = stated_paths "links" { inherit announcement; };
    expectation = [ ".config/claude/hooks/peon-ping/packs" ];
  }
  {
    name = "the accounts keep their projects apart while they are separated";
    outcome = elem ".config/claudework/projects" (
      stated_paths "links" { accounts = work_accounts; }
    );
    expectation = false;
  }
  {
    name = "shared accounts use the projects of the base account";
    outcome = stated_paths "links" {
      accounts = work_accounts // {
        project_sharing = "sharing";
      };
    };
    expectation = [ ".config/claudework/projects" ];
  }
  {
    name = "a token file adds the program that runs without a login";
    outcome = stated_programs { token_file = "/run/secrets/claude"; };
    expectation = [
      "claude"
      "claude-headless"
    ];
  }
  {
    name = "a desktop adds a launcher, its entries and the icons";
    outcome = stated_programs { inherit desktop; };
    expectation = [
      "claude"
      "claude-desktop"
      "com.anthropic.Claude.desktop"
      "claude-desktop-url-handler"
      "claude-desktop-icons"
    ];
  }
  {
    name = "every directory of an account and mcp-remote persist across a boot";
    outcome = persistent_directories { accounts = work_accounts; };
    expectation = [
      ".config/claude"
      ".config/Claude"
      ".config/claudework"
      ".config/Claudework"
      ".config/mcp-remote"
    ];
  }
  {
    name = "claude_code runs no step of its own without a desktop";
    outcome = step_names { };
    expectation = [ ];
  }
  {
    name = "a desktop adds the step that empties the servers of every profile";
    outcome = step_names { inherit desktop; };
    expectation = [ "claude_desktop_servers" ];
  }
  {
    name = "claude_code gives the multiplexer the labels of the account and the usage";
    outcome = map label_name label_work.labels;
    expectation = [
      "claude-account-label"
      "claude-usage-label"
    ];
  }
  {
    name = "the multiplexer offers the person the commands of both labels";
    outcome = {
      inherit (multiplexer_instance) errors;
      programs = program_names multiplexer_instance.contributions;
    };
    expectation = {
      errors = [ ];
      programs = [
        "herdr"
        "herdr-ls"
        "claude-account-label"
        "claude-usage-label"
      ];
    };
  }
  {
    name = "the instructions of the role are the file CLAUDE.md of every account";
    outcome = instructions_source;
    expectation = "${writeText "CLAUDE.md" "Be brief."}";
  }
  {
    name = "the settings of claude_code in the machine are the text of its implementation";
    outcome = fixture.file_source settings_path plain_instance.contributions;
    expectation = "${writeText "claude-code-settings.json" (settings_text { })}";
  }
  {
    name = "claude_code requests every permission by default";
    outcome = permission_document { };
    expectation = {
      skipDangerousModePermissionPrompt = [ "false" ];
      defaultMode = [ "default" ];
    };
  }
  {
    name = "the bypass of permissions is a setting and skips its warning";
    outcome = permission_document { permission_mode = "permission_bypass"; };
    expectation = {
      skipDangerousModePermissionPrompt = [ "true" ];
      defaultMode = [ "bypassPermissions" ];
    };
  }
  {
    name = "the mode of permissions is a mode Claude Code knows";
    outcome = settings_errors { permission_mode = "bypassPermissions"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "claude_code separates its accounts and states no option by default";
    outcome = {
      inherit (filled_settings) announcement desktop token_file;
      inherit (filled_settings.accounts) names project_sharing;
    };
    expectation = {
      announcement = null;
      desktop = null;
      token_file = null;
      names = [ ];
      project_sharing = "separation";
    };
  }
  {
    name = "the sharing of projects is a sharing or a separation alone";
    outcome = settings_errors { accounts.project_sharing = "isolation"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an announcement without its package misses a field";
    outcome = settings_errors { announcement = { }; };
    expectation = [ "field_absence" ];
  }
  {
    name = "claude_code serves the agent client protocol with claude-agent-acp";
    outcome = filled_settings.agent_server.package.pname;
    expectation = "claude-agent-acp";
  }
  {
    name = "the agent server of claude_code runs the program of the base account";
    outcome = {
      inherit (server_instance) errors;
      inherit (agent_server) program arguments;
      executable = match executable_pattern server_executable != null;
    };
    expectation = {
      errors = [ ];
      program = "${stub_server}/bin/claude-agent-acp";
      arguments = [ ];
      executable = true;
    };
  }
  {
    name = "the program of an account passes the arguments of the person after its own flags";
    outcome = match invocation_pattern claude_text != null;
    expectation = true;
  }
  {
    name = "the handler of claude links reads the account only where its file exists";
    outcome = match handler_pattern handler_text != null;
    expectation = true;
  }
]
