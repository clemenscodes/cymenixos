{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling type;
  inherit (builtins)
    baseNameOf
    concatStringsSep
    elem
    elemAt
    filter
    fromJSON
    head
    length
    match
    readFile
    replaceStrings
    toJSON
    ;
  inherit (cymenixos.packages) writeText;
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
  label_work = labelled_instance.interface;
  label_name = stated_label: stated_label.name;
  label_names = [
    "claude-account-label"
    "claude-usage-label"
  ];
  label_program_presence = name: elem name label_names;
  stated_homes = settings: (assistant_instance settings).realization.home;
  stated_programs = settings: program_names (stated_homes settings);
  stated_paths =
    name: settings:
    let
      homes = stated_homes settings;
    in
    entry_paths name homes;
  skill_presence = path: match "[.]config/claude/skills/.*" path != null;
  skill_absence = path: !(skill_presence path);
  file_mode = file: { inherit (file) path mode; };
  mode_presence = file: (file.mode or "0644") != "0644";
  announced_files = cymenixos.linux.field_values [ "files" ] (stated_homes {
    inherit announcement;
  });
  persistent_directories =
    settings:
    cymenixos.linux.field_values [
      "persistence"
      "directories"
    ] (stated_homes settings);
  activation_invocations = cymenixos.linux.field_values [ "activation" ];
  script_text =
    invocation:
    let
      inherit (invocation) arguments;
    in
    (elemAt arguments (length arguments - 1)).text;
  script_name =
    invocation: head (match "/nix/store/[a-z0-9]+-(.*)" (script_text invocation));
  script_names =
    settings: map script_name (activation_invocations (stated_homes settings));
  instructions_path = ".config/claude/CLAUDE.md";
  instructions_source = fixture.file_source instructions_path instructed_instance.realization.home;
  file_text = _: text: text;
  text_packages = cymenixos.packages // {
    writeText = file_text;
  };
  text_cymenixos = cymenixos // {
    packages = text_packages;
  };
  text_adapter = import ../. { cymenixos = text_cymenixos; };
  settings_path = ".config/claude/settings.json";
  no_dependencies = {
    theme = null;
    notifications = null;
  };
  dependency_outcome =
    {
      value ? { },
      dependencies,
    }:
    (text_adapter.implementation {
      entries.user = "alice";
      node = filling {
        type = port_node.port.settings;
        value = { };
      };
      settings = filling {
        type = adapter.settings;
        inherit value;
      };
      inherit dependencies;
    }).interface.realization.home;
  dark_theme = {
    name = "dark";
    mode = "dark_mode";
  };
  theme_dependencies = no_dependencies // {
    theme = dark_theme;
  };
  theme_invocations = activation_invocations;
  theme_script =
    arguments:
    script_text (head (theme_invocations (dependency_outcome arguments)));
  theme_template = readFile ../foreign_code/claude-theme.sh;
  theme_text =
    theme: account_name:
    replaceStrings
      [ "@account@" "@jq@" "@coreutils@" "@theme@" ]
      [
        account_name
        "${cymenixos.packages.jq}/bin/jq"
        "${cymenixos.packages.coreutils}/bin"
        (cymenixos.packages.lib.escapeShellArg theme)
      ]
      theme_template;
  announcement_path = ".config/claude/hooks/peon-ping/config.json";
  desktop_notifications =
    arguments:
    (fromJSON (
      fixture.file_source announcement_path (dependency_outcome arguments)
    )).desktop_notifications;
  notification_dependencies = no_dependencies // {
    notifications.sender = "/bin/notify-send";
  };
  settings_text =
    value:
    let
      outcome = text_adapter.implementation {
        entries.user = "alice";
        node = filling {
          type = port_node.port.settings;
          value = { };
        };
        settings = filling {
          type = adapter.settings;
          inherit value;
        };
        dependencies = no_dependencies;
      };
    in
    fixture.file_source settings_path outcome.interface.realization.home;
  settings_value =
    pattern: settings: match ".*${pattern}.*" (settings_text settings);
  stub_application = application: {
    inherit (application) name text;
    outPath = "/stub/${application.name}";
    type = "derivation";
    meta.mainProgram = application.name;
  };
  program_packages = text_packages // {
    writeShellApplication = stub_application;
  };
  program_adapter = import ../. {
    cymenixos = text_cymenixos // {
      packages = program_packages;
    };
  };
  program_homes =
    value:
    (program_adapter.implementation {
      entries.user = "alice";
      node = filling {
        type = port_node.port.settings;
        value = { };
      };
      settings = filling {
        type = adapter.settings;
        inherit value;
      };
      dependencies = no_dependencies;
    }).interface.realization.home;
  base_program_text =
    value:
    let
      homes = program_homes value;
      programs = cymenixos.linux.field_values [ "programs" ] homes;
      base_presence = program: program.name == "claude";
    in
    (head (filter base_presence programs)).text;
  invocation_line =
    value: match ".*\n(exec [^\n]*)\n.*" (base_program_text value + "\n");
  packages_claude = "${cymenixos.packages.claude-code}";
  server_path = toJSON { mcpServers = { }; };
  behaviour_document = settings: {
    model = settings_value ''"model":"([^"]*)"'' settings;
    effort = settings_value ''"effortLevel":"([^"]*)"'' settings;
    environment = settings_value ''"env":[{]([^}]*)[}]'' settings;
  };
  guard_hook = hook: baseNameOf hook.command;
  guard_group = group: {
    inherit (group) matcher;
    hooks = map guard_hook group.hooks;
  };
  guard_groups =
    settings:
    let
      homes = program_homes settings;
      document = fromJSON (fixture.file_source settings_path homes);
    in
    map guard_group (document.hooks.PreToolUse or [ ]);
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
    outcome = program_names plain_instance.realization.home;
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
    name = "claude_code writes thirteen skills for the base account";
    outcome = length (
      filter skill_presence (entry_paths "files" plain_instance.realization.home)
    );
    expectation = 13;
  }
  {
    name = "the base account receives its settings and no instructions by default";
    outcome = filter skill_absence (
      entry_paths "files" plain_instance.realization.home
    );
    expectation = [ ".config/claude/settings.json" ];
  }
  {
    name = "claude_code links nothing by default";
    outcome = entry_paths "links" plain_instance.realization.home;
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
    name = "an announcement writes peon-ping below the hooks of the account";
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
    name = "the accounts retain their projects apart while they are separated";
    outcome = elem ".config/claudework/projects" (
      stated_paths "links" { accounts = work_accounts; }
    );
    expectation = false;
  }
  {
    name = "shared accounts use the projects of the base account";
    outcome = stated_paths "links" {
      accounts = work_accounts // {
        project_sharing = true;
      };
    };
    expectation = [ ".config/claudework/projects" ];
  }
  {
    name = "a token adds the program that runs without a login and offers its secret";
    outcome = {
      programs = stated_programs { token = fixture.secret; };
      secrets = cymenixos.linux.field_values [ "secrets" ] (stated_homes {
        token = fixture.secret;
      });
    };
    expectation = {
      programs = [
        "claude"
        "claude-headless"
      ];
      secrets = [
        {
          name = "claude_code/token";
          source = "${fixture.secret}";
          owner = "alice";
          mode = "0400";
          provision_path = null;
        }
      ];
    };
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
    name = "claude_code runs no invocation of its own without a desktop";
    outcome = script_names { };
    expectation = [ ];
  }
  {
    name = "a desktop adds the invocation that empties the servers of every profile";
    outcome = script_names { inherit desktop; };
    expectation = [ "claude-desktop-servers" ];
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
    name = "the multiplexer offers the account the commands of both labels";
    outcome = {
      inherit (multiplexer_instance) errors;
      programs = filter label_program_presence (
        program_names multiplexer_instance.realization.home
      );
    };
    expectation = {
      errors = [ ];
      programs = label_names;
    };
  }
  {
    name = "the instructions of the role are the file CLAUDE.md of every account";
    outcome = instructions_source;
    expectation = "${writeText "CLAUDE.md" "Be brief."}";
  }
  {
    name = "the settings of claude_code in the machine are the text of its implementation";
    outcome = fixture.file_source settings_path plain_instance.realization.home;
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
    name = "claude_code leaves the model, the effort and the environment to Claude Code";
    outcome = behaviour_document { };
    expectation = {
      model = null;
      effort = null;
      environment = null;
    };
  }
  {
    name = "a declared model, effort and environment reach the settings of claude_code";
    outcome = behaviour_document {
      model = "opus";
      effort = "high";
      environment.CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS = "1";
    };
    expectation = {
      model = [ "opus" ];
      effort = [ "high" ];
      environment = [ ''"CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS":"1"'' ];
    };
  }
  {
    name = "claude_code runs no guard before a tool by default";
    outcome = guard_groups { };
    expectation = [ ];
  }
  {
    name = "the declared guards run before the tools they watch";
    outcome = guard_groups {
      guards = [
        "azure_devops_write"
        "shell_hazard"
        "commit_attribution"
        "unsigned_commit"
      ];
    };
    expectation = [
      {
        matcher = "Bash";
        hooks = [
          "block-unsigned-commit"
          "block-commit-attribution"
          "block-shell-footgun"
        ];
      }
      {
        matcher = "mcp__azure-devops__";
        hooks = [ "block-azure-devops-write" ];
      }
      {
        matcher = "mcp__.*";
        hooks = [ "block-commit-attribution" ];
      }
    ];
  }
  {
    name = "a guard of the shell alone watches only Bash";
    outcome = guard_groups { guards = [ "shell_hazard" ]; };
    expectation = [
      {
        matcher = "Bash";
        hooks = [ "block-shell-footgun" ];
      }
    ];
  }
  {
    name = "a guard is one claude_code knows";
    outcome = settings_errors { guards = [ "everything" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the effort is a level Claude Code knows";
    outcome = settings_errors { effort = "highest"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the program of an account passes no argument of its own by default";
    outcome = invocation_line { };
    expectation = [
      "exec \"${packages_claude}/bin/claude\" --mcp-config=${server_path} \"$@\""
    ];
  }
  {
    name = "the declared arguments precede the flags of every account";
    outcome = invocation_line {
      arguments = [ "--dangerously-skip-permissions" ];
    };
    expectation = [
      (
        "exec \"${packages_claude}/bin/claude\" --dangerously-skip-permissions"
        + " --mcp-config=${server_path} \"$@\""
      )
    ];
  }
  {
    name = "the mode of permissions is a mode Claude Code knows";
    outcome = settings_errors { permission_mode = "bypassPermissions"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "claude_code separates its accounts and states no option by default";
    outcome = {
      inherit (filled_settings) announcement desktop token;
      inherit (filled_settings.accounts) names project_sharing;
    };
    expectation = {
      announcement = null;
      desktop = null;
      token = null;
      names = [ ];
      project_sharing = false;
    };
  }
  {
    name = "the sharing of projects is a boolean, never a text";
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
    name = "the program of an account passes the arguments of the account after its own flags";
    outcome = match invocation_pattern claude_text != null;
    expectation = true;
  }
  {
    name = "the handler of claude links reads the account only where its file exists";
    outcome = match handler_pattern handler_text != null;
    expectation = true;
  }
  {
    name = "without a theme claude_code leaves the theme of Claude Code alone";
    outcome = theme_invocations (dependency_outcome {
      dependencies = no_dependencies;
    });
    expectation = [ ];
  }
  {
    name = "the mode of the theme reaches the state of the base account and every further account";
    outcome = theme_script {
      value.accounts = work_accounts;
      dependencies = theme_dependencies;
    };
    expectation = concatStringsSep "" [
      (theme_text "dark-ansi" "")
      (theme_text "dark-ansi" "work")
    ];
  }
  {
    name = "the mode of the exception of the appearance wins over the theme";
    outcome = theme_script {
      value.appearance.theme.mode = "light_mode";
      dependencies = theme_dependencies;
    };
    expectation = theme_text "light-ansi" "";
  }
  {
    name = "an exception that declines the theme leaves the theme of Claude Code alone";
    outcome = theme_invocations (dependency_outcome {
      value.appearance.theme = null;
      dependencies = theme_dependencies;
    });
    expectation = [ ];
  }
  {
    name = "peon-ping notifies on the desktop where the flavor serves notifications";
    outcome = desktop_notifications {
      value = { inherit announcement; };
      dependencies = notification_dependencies;
    };
    expectation = true;
  }
  {
    name = "assistants that decline notifications retain peon-ping off the desktop";
    outcome = desktop_notifications {
      value = {
        inherit announcement;
        notifications = false;
      };
      dependencies = notification_dependencies;
    };
    expectation = false;
  }
  {
    name = "without notifications peon-ping stays off the desktop whatever it states";
    outcome = map desktop_notifications [
      {
        value = { inherit announcement; };
        dependencies = no_dependencies;
      }
      {
        value = {
          inherit announcement;
          notifications = true;
        };
        dependencies = no_dependencies;
      }
    ];
    expectation = [
      false
      false
    ];
  }
]
