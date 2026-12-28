{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    process
    structure
    type
    ;
  inherit (builtins)
    attrNames
    attrValues
    concatLists
    concatMap
    elem
    filter
    readFile
    replaceStrings
    toJSON
    ;
  inherit (packages)
    applyPatches
    bash
    bashInteractive
    buildEnv
    coreutils
    fetchFromGitHub
    gnugrep
    jq
    lib
    procps
    python3
    shfmt
    writeShellApplication
    writeText
    writeTextFile
    ;
  inherit (lib)
    concatMapStrings
    escapeShellArg
    filterAttrs
    genAttrs
    getExe
    optional
    optionalAttrs
    optionalString
    optionals
    zipAttrsWith
    ;
  inherit (structure) field list_field option_field;
  foreign_file = name: ./foreign_code + "/${name}";
  foreign_text = name: readFile (foreign_file name);
  handler_entry_name = "com.anthropic.Claude-url-handler.desktop";
  handler_name = "claude-desktop-url-handler";
  configuration_directory = account_name: ".config/claude${account_name}";
  announcement_directory =
    account_name: "${configuration_directory account_name}/hooks/peon-ping";
  superpowers = fetchFromGitHub {
    owner = "obra";
    repo = "superpowers";
    rev = "896224c4b1879920ab573417e68fd51d2ccc9072";
    hash = "sha256-+lT2a/qq0SF4k0PgnEDKiuidVlZX2p0vEso4d/5T1os=";
  };
  superpowers_skills = applyPatches {
    name = "superpowers-skills";
    src = "${superpowers}/skills";
    postPatch = foreign_text "superpowers-skills.sh";
  };
  skill_names = [
    "brainstorming"
    "dispatching-parallel-agents"
    "executing-plans"
    "finishing-a-development-branch"
    "receiving-code-review"
    "requesting-code-review"
    "subagent-driven-development"
    "systematic-debugging"
    "test-driven-development"
    "using-git-worktrees"
    "verification-before-completion"
    "writing-plans"
    "writing-skills"
  ];
  skill_file = directory: skill_name: {
    path = "${directory}/skills/${skill_name}";
    source = "${superpowers_skills}/${skill_name}";
  };
  sound_packs = fetchFromGitHub {
    owner = "PeonPing";
    repo = "og-packs";
    rev = "v1.3.0";
    hash = "sha256-zrpdEQFWWeX0V2nGRU8MYLB8HnoSpP+kFij+A5Ymj74=";
  };
  announcement_configuration =
    desktop_notifications:
    writeText "peon-ping-config" (toJSON {
      default_pack = "peasant";
      volume = 0.7;
      enabled = true;
      inherit desktop_notifications;
      categories = {
        "session.start" = true;
        "task.complete" = true;
        "task.error" = false;
        "input.required" = true;
        "resource.limit" = true;
        "user.spam" = true;
      };
    });
  claude_themes = {
    dark_mode = "dark-ansi";
    light_mode = "light-ansi";
  };
  notification_program =
    sender:
    writeShellApplication {
      name = "notify-send";
      text = ''
        exec ${sender} "$@"
      '';
    };
  server_configuration = writeText "claude-code-mcp-config.json" (toJSON {
    mcpServers = { };
  });
  desktop_server_configuration = writeText "claude-desktop-mcp-servers.json" (
    toJSON { }
  );
  shell_options = [
    "-o"
    "errexit"
    "-o"
    "nounset"
    "-o"
    "pipefail"
  ];
  hook_program =
    name: tool:
    writeShellApplication {
      inherit name;
      runtimeInputs = [
        jq
        tool
      ];
      text = foreign_text "${name}.sh";
    };
  hook_path = name: tool: getExe (hook_program name tool);
  unsigned_commit_hook = hook_path "block-unsigned-commit" gnugrep;
  shell_hazard_hook = hook_path "block-shell-footgun" gnugrep;
  azure_devops_write_hook = hook_path "block-azure-devops-write" procps;
  attribution_text =
    replaceStrings
      [ "@python@" "@hook@" ]
      [
        "${python3}/bin/python3"
        "${./foreign_code/block-commit-attribution.py}"
      ]
      (foreign_text "block-commit-attribution.sh");
  attribution_program = writeShellApplication {
    name = "block-commit-attribution";
    runtimeInputs = [ shfmt ];
    text = attribution_text;
  };
  attribution_hook = getExe attribution_program;
  command_hook = program: timeout: {
    type = "command";
    command = program;
    inherit timeout;
  };
  asynchronous_hook = program: command_hook program 10 // { async = true; };
  hook_group = matcher: hooks: { inherit matcher hooks; };
  sound_group = matcher: sound_hook: [ (hook_group matcher [ sound_hook ]) ];
  guard_names = [
    "unsigned_commit"
    "commit_attribution"
    "shell_hazard"
    "azure_devops_write"
  ];
  guard = type.enumeration guard_names;
  shell_guard_hooks = {
    unsigned_commit = [ (command_hook unsigned_commit_hook 10) ];
    commit_attribution = [ (command_hook attribution_hook 10) ];
    shell_hazard = [ (command_hook shell_hazard_hook 10) ];
    azure_devops_write = [ ];
  };
  guard_shell_hooks = name: shell_guard_hooks.${name};
  azure_devops_group = hook_group "mcp__azure-devops__" [
    (command_hook azure_devops_write_hook 10)
  ];
  server_attribution_group = hook_group "mcp__.*" [
    (command_hook attribution_hook 10)
  ];
  safety_hooks =
    guards:
    let
      guard_presence = name: elem name guards;
      declared_guards = filter guard_presence guard_names;
      shell_hooks = concatMap guard_shell_hooks declared_guards;
      groups =
        optional (shell_hooks != [ ]) (hook_group "Bash" shell_hooks)
        ++ optional (guard_presence "azure_devops_write") azure_devops_group
        ++ optional (guard_presence "commit_attribution") server_attribution_group;
    in
    optionalAttrs (groups != [ ]) { PreToolUse = groups; };
  hook_union = zipAttrsWith (_: concatLists);
  text_program =
    name:
    writeShellApplication {
      inherit name;
      runtimeInputs = [
        jq
        coreutils
      ];
      text = foreign_text "${name}.sh";
    };
  label = name: text_name: {
    inherit name;
    agent = "claude";
    program = getExe (text_program text_name);
  };
  account_label = label "claude-account-label" "claude-account-name";
  usage_label = label "claude-usage-label" "claude-usage-text";
  label_hook =
    stated_label:
    writeShellApplication {
      name = "${stated_label.name}-hook";
      text = ''
        if command -v ${stated_label.name} > /dev/null; then
          exec ${stated_label.name} "$@"
        fi
      '';
    };
  account_hook = command_hook (getExe (label_hook account_label)) 15 // {
    async = true;
  };
  label_hooks.SessionStart = [ (hook_group "" [ account_hook ]) ];
  status_line = {
    type = "command";
    command = getExe (label_hook usage_label);
    refreshInterval = 60;
  };
  cowork_text =
    replaceStrings
      [ "@jq@" "@superpowers@" "@date@" ]
      [
        "${jq}/bin/jq"
        "${superpowers}"
        "${coreutils}/bin/date"
      ]
      (foreign_text "claude-cowork-plugin-sync.sh");
  cowork_program = writeShellApplication {
    name = "claude-cowork-plugin-sync";
    excludeShellChecks = [ "SC2016" ];
    text = cowork_text;
  };
  account_suffix =
    account_name: optionalString (account_name != "") " ${account_name}";
  launcher_title = account_name: "Claude${account_suffix account_name}";
  permission_modes = {
    confirmation = "default";
    edit_acceptance = "acceptEdits";
    planning = "plan";
    permission_bypass = "bypassPermissions";
  };
  permission_mode = type.enumeration (attrNames permission_modes);
  efforts = type.enumeration [
    "low"
    "medium"
    "high"
    "xhigh"
    "max"
  ];
  argument_word = argument: "${escapeShellArg argument} ";
  value_presence = _: value: value != null && value != { };
  accounts = structure "claude_code accounts" {
    names = list_field type.text;
    project_sharing = field type.boolean { default = false; };
  };
  package_structure =
    name: structure name { package = field type.derivation { }; };
  agent_server = structure "claude_code agent server" {
    package = field type.derivation { default = packages.claude-agent-acp; };
  };
in
adapter {
  port = ports.flavors.applications.development.assistants;
  name = "claude_code";
  realizations = [ "home" ];
  kernel_interfaces = [ "linux" ];
  dependencies = {
    secrets = type.required_map (type.adapter ports.flavors.security.secrets);
    theme = type.option (type.adapter ports.flavors.appearance.theme);
    notifications = type.option (
      type.adapter ports.flavors.session.desktop.notifications
    );
  };
  settings = structure "claude_code" {
    appearance = field cymenixos.appearance.structures.exception {
      default = { };
    };
    notifications = option_field type.boolean;
    package = field type.derivation { default = packages.claude-code; };
    accounts = field accounts { default = { }; };
    announcement = option_field (package_structure "claude_code announcement");
    desktop = option_field (package_structure "claude_code desktop");
    agent_server = field agent_server { default = { }; };
    token = option_field cymenixos.secrets.structures.secret;
    permission_mode = field permission_mode { default = "confirmation"; };
    arguments = list_field type.text;
    guards = list_field guard;
    model = option_field type.text;
    effort = option_field efforts;
    environment = field (type.map type.text) { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      entries,
      ...
    }:
    let
      inherit (settings) package token;
      token_presence = token != null;
      token_secret = cymenixos.secrets.reading {
        publications = dependencies.secrets;
        path = [
          "adapters"
          "claude_code"
          "token"
        ];
        owner = entries.user;
        name = "claude_code/token";
        source = token;
      };
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = settings.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      theme = theme_concern.value;
      theme_presence = theme != null;
      inherit (dependencies) notifications;
      notification_presence =
        (settings.notifications == null || settings.notifications)
        && notifications != null;
      notification_programs = optional notification_presence (
        notification_program notifications.sender
      );
      account_names = [ "" ] ++ settings.accounts.names;
      announcement_presence = settings.announcement != null;
      desktop_presence = settings.desktop != null;
      sharing_presence = settings.accounts.project_sharing;
      announcement_package = settings.announcement.package;
      desktop_package = settings.desktop.package;
      claude_text =
        account_name:
        replaceStrings
          [
            "@shell@"
            "@account@"
            "@claude_code@"
            "@arguments@"
            "@servers@"
          ]
          [
            "${bashInteractive}/bin/bash"
            account_name
            "${package}/bin/claude"
            (concatMapStrings argument_word settings.arguments)
            "${server_configuration}"
          ]
          (foreign_text "claude.sh");
      claude_program =
        account_name:
        writeShellApplication {
          name = "claude${account_name}";
          text = claude_text account_name;
        };
      claude_programs = genAttrs account_names claude_program;
      claude_path = account_name: getExe claude_programs.${account_name};
      server_program = "${settings.agent_server.package}/bin/claude-agent-acp";
      server_invocation = process.invocation server_program [ ] // {
        environment.CLAUDE_CODE_EXECUTABLE = claude_path "";
      };
      announcement_text =
        program_name: account_name:
        replaceStrings
          [ "@account@" "@program@" ]
          [
            account_name
            "${announcement_package}/bin/${program_name}"
          ]
          (foreign_text "peon.sh");
      announcement_program =
        program_name: account_name:
        writeShellApplication {
          name = program_name;
          runtimeInputs = notification_programs;
          text = announcement_text program_name account_name;
        };
      sound_programs = genAttrs account_names (announcement_program "peon");
      selection_programs = genAttrs account_names (
        announcement_program "hook-handle-use"
      );
      sound_path = account_name: getExe sound_programs.${account_name};
      selection_path = account_name: getExe selection_programs.${account_name};
      announcement_hooks =
        account_name:
        let
          sound_hook = asynchronous_hook (sound_path account_name);
          selection_hook = command_hook (selection_path account_name) 5;
        in
        {
          SessionStart = [
            (hook_group "" [ (command_hook (sound_path account_name) 10) ])
          ];
          SessionEnd = sound_group "" sound_hook;
          SubagentStart = sound_group "" sound_hook;
          UserPromptSubmit = sound_group "" sound_hook ++ [
            (hook_group "" [ selection_hook ])
          ];
          Stop = sound_group "" sound_hook;
          Notification = sound_group "" sound_hook;
          PermissionRequest = sound_group "" sound_hook;
          PostToolUseFailure = sound_group "Bash" sound_hook;
          PreCompact = sound_group "" sound_hook;
        };
      account_hooks =
        account_name:
        hook_union (
          [
            (safety_hooks settings.guards)
            label_hooks
          ]
          ++ optional announcement_presence (announcement_hooks account_name)
        );
      bypass_presence = settings.permission_mode == "permission_bypass";
      behaviour_document = filterAttrs value_presence {
        inherit (settings) model;
        effortLevel = settings.effort;
        env = settings.environment;
      };
      settings_document =
        account_name:
        behaviour_document
        // {
          "$schema" = "https://json.schemastore.org/claude-code-settings.json";
          skipDangerousModePermissionPrompt = bypass_presence;
          permissions.defaultMode = permission_modes.${settings.permission_mode};
          statusLine = status_line;
          hooks = account_hooks account_name;
        };
      settings_text = account_name: toJSON (settings_document account_name);
      settings_file =
        account_name:
        writeText "claude-code-settings.json" (settings_text account_name);
      instructions_presence = node.instructions != null;
      instructions_file = writeText "CLAUDE.md" node.instructions;
      instructions_entry = directory: {
        path = "${directory}/CLAUDE.md";
        source = "${instructions_file}";
      };
      announcement_files =
        account_name:
        let
          directory = announcement_directory account_name;
        in
        [
          {
            path = "${directory}/peon.sh";
            source = sound_path account_name;
            mode = "0755";
          }
          {
            path = "${directory}/skills";
            source = "${announcement_package}/share/peon-ping/skills";
          }
          {
            path = "${directory}/config.json";
            source = "${announcement_configuration notification_presence}";
          }
        ];
      account_files =
        account_name:
        let
          directory = configuration_directory account_name;
        in
        map (skill_file directory) skill_names
        ++ optionals announcement_presence (announcement_files account_name)
        ++ optional instructions_presence (instructions_entry directory)
        ++ [
          {
            path = "${directory}/settings.json";
            source = "${settings_file account_name}";
          }
        ];
      pack_link = account_name: {
        path = "${announcement_directory account_name}/packs";
        target = "${sound_packs}";
      };
      project_link = account_name: {
        path = "${configuration_directory account_name}/projects";
        target = "../claude/projects";
      };
      account_links =
        account_name:
        optional announcement_presence (pack_link account_name)
        ++ optional (sharing_presence && account_name != "") (
          project_link account_name
        );
      headless_text = replaceStrings [ "@token_file@" ] [ token_secret.path ] (
        foreign_text "claude-headless.sh"
      );
      headless_program = writeShellApplication {
        name = "claude-headless";
        text = headless_text;
      };
      headless_programs = optional token_presence headless_program;
      announcement_programs = optionals announcement_presence [
        sound_programs.""
        selection_programs.""
      ];
      launcher_text =
        account_name:
        replaceStrings
          [ "@account@" "@claude@" "@synchronization@" "@claude_desktop@" ]
          [
            account_name
            (claude_path account_name)
            (getExe cowork_program)
            "${desktop_package}/bin/claude-desktop"
          ]
          (foreign_text "claude-desktop.sh");
      launcher_program =
        account_name:
        writeShellApplication {
          name = "claude-desktop${account_name}";
          text = launcher_text account_name;
        };
      launcher_programs = genAttrs account_names launcher_program;
      launcher_path = account_name: getExe launcher_programs.${account_name};
      launcher_entry_text =
        account_name:
        replaceStrings
          [ "@name@" "@launcher@" ]
          [
            (launcher_title account_name)
            (launcher_path account_name)
          ]
          (foreign_text "com.anthropic.Claude.desktop");
      launcher_entry =
        account_name:
        let
          entry_name = "com.anthropic.Claude${account_name}.desktop";
        in
        writeTextFile {
          name = entry_name;
          destination = "/share/applications/${entry_name}";
          text = launcher_entry_text account_name;
        };
      launcher_case =
        account_name:
        "\"${account_name}\") exec ${launcher_path account_name} \"$@\" ;;\n";
      handler_text =
        replaceStrings
          [ "@cases@" "@launcher@" ]
          [
            (concatMapStrings launcher_case account_names)
            (launcher_path "")
          ]
          (foreign_text "claude-desktop-url-handler.sh");
      scheme_handler = writeShellApplication {
        name = handler_name;
        text = handler_text;
      };
      handler_entry_text =
        replaceStrings [ "@handler@" ] [ (getExe scheme_handler) ]
          (foreign_text handler_entry_name);
      scheme_handler_entry = writeTextFile {
        name = handler_name;
        destination = "/share/applications/${handler_entry_name}";
        text = handler_entry_text;
      };
      desktop_icons = buildEnv {
        name = "claude-desktop-icons";
        paths = [ desktop_package ];
        pathsToLink = [ "/share/icons" ];
      };
      desktop_server_text =
        account_name:
        replaceStrings
          [ "@account@" "@jq@" "@servers@" ]
          [
            account_name
            "${jq}/bin/jq"
            "${desktop_server_configuration}"
          ]
          (foreign_text "claude-desktop-servers.sh");
      desktop_server_script = writeText "claude-desktop-servers" (
        concatMapStrings desktop_server_text account_names
      );
      server_cleanup = process.invocation "${bash}/bin/bash" (
        shell_options ++ [ "${desktop_server_script}" ]
      );
      desktop_invocations = optional desktop_presence server_cleanup;
      theme_text =
        account_name:
        replaceStrings
          [ "@account@" "@jq@" "@coreutils@" "@theme@" ]
          [
            account_name
            "${jq}/bin/jq"
            "${coreutils}/bin"
            (escapeShellArg claude_themes.${theme.mode})
          ]
          (foreign_text "claude-theme.sh");
      theme_script = writeText "claude-theme" (
        concatMapStrings theme_text account_names
      );
      theme_invocation = process.invocation "${bash}/bin/bash" (
        shell_options ++ [ "${theme_script}" ]
      );
      theme_invocations = optional theme_presence theme_invocation;
      account_persistence = account_name: [
        (configuration_directory account_name)
        ".config/Claude${account_name}"
      ];
      persistent_directories = concatMap account_persistence account_names ++ [
        ".config/mcp-remote"
      ];
      desktop_programs = optionals desktop_presence (
        attrValues launcher_programs
        ++ map launcher_entry account_names
        ++ [
          scheme_handler_entry
          desktop_icons
        ]
      );
    in
    {
      errors = theme_concern.errors ++ optionals token_presence token_secret.errors;
      interface = {
        agent_server = server_invocation;
        labels = [
          account_label
          usage_label
        ];
        realization.home = [
          {
            programs =
              attrValues claude_programs
              ++ announcement_programs
              ++ headless_programs
              ++ desktop_programs;
            files = concatMap account_files account_names;
            links = concatMap account_links account_names;
            activation = theme_invocations ++ desktop_invocations;
            persistence.directories = persistent_directories;
            secrets = optional token_presence token_secret.offer;
          }
        ];
      };
    };
}
