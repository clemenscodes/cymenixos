{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (builtins)
    attrNames
    attrValues
    concatMap
    concatStringsSep
    elem
    filter
    head
    listToAttrs
    match
    readFile
    replaceStrings
    ;
  inherit (cymenixos.packages)
    lib
    writeText
    zsh-autosuggestions
    zsh-history-substring-search
    zsh-syntax-highlighting
    ;
  inherit (lib)
    foldr
    optional
    optionalString
    take
    ;
  inherit (cymenixos)
    filling
    type
    ;
  home_values =
    stated_instance:
    map (
      value:
      filling {
        type = cymenixos.linux.structures.channels.home;
        inherit value;
      }
    ) stated_instance.realization.home;
  inherit (fixture)
    instance
    entry_paths
    program_names
    session_variables
    file_source
    ;
  adapter = cymenixos.tree.nodes."flavors/session/shell".adapters.zsh;
  shell_instance =
    instance_arguments:
    instance (
      {
        key = "shell";
        scope = "session";
      }
      // instance_arguments
    );
  zsh_flavor.session.shell.adapter = "zsh";
  zsh_instance = shell_instance { flavor = zsh_flavor; };
  inherit (zsh_instance) interface;
  realization_values = home_values zsh_instance;
  run_command_source =
    instance_arguments:
    let
      run_command_instance = shell_instance instance_arguments;
    in
    file_source ".config/zsh/.zshrc" (home_values run_command_instance);
  foreign_text = name: readFile (../foreign_code + "/${name}");
  highlighting_template = foreign_text "highlighting.zsh";
  quotation = text: "'${replaceStrings [ "'" ] [ "'\\''" ] text}'";
  language_texts =
    part: stated_work:
    let
      text = stated_work.initialization.${part}.z_shell or null;
    in
    optional (text != null) text;
  initialization_text =
    part: stated_values:
    concatStringsSep "\n" (concatMap (language_texts part) stated_values);
  record_aliases = stated_record: aliases: aliases // stated_record.aliases;
  catppuccin =
    cymenixos.tree.nodes."flavors/appearance/theme".adapters.catppuccin;
  catppuccin_settings = filling {
    type = catppuccin.settings;
    value = { };
  };
  catppuccin_palette =
    (catppuccin.implementation {
      node.shape.corner_radius = null;
      settings = catppuccin_settings;
    }).interface.palette;
  stated_option = name: presence: if presence then name else "NO_${name}";
  option_line = name: "setopt ${name}";
  section =
    presence: name: placeholders: values:
    optionalString presence (
      replaceStrings placeholders values (foreign_text name)
    );
  run_command_text =
    {
      settings ? { },
      node ? { },
      records ? [ ],
      palette ? null,
    }:
    let
      stated_settings = filling {
        type = adapter.settings;
        value = settings;
      };
      stated_node = filling {
        type = adapter.port.settings;
        value = node;
      };
      inherit (stated_settings)
        framework
        suggestions
        highlighting
        ;
      inherit (stated_settings.history) file search;
      inherit (stated_node) history;
      stated_values = map (stated_record: stated_record.value) records;
      aliases = foldr record_aliases { } records // stated_settings.aliases;
      alias_line = name: "alias -- ${name}=${quotation aliases.${name}}";
      exclusion = name: elem name history.exclusions;
      history_options = [
        (stated_option "SHARE_HISTORY" (history.scope == "account"))
        (stated_option "HIST_IGNORE_DUPS" (exclusion "consecutive_duplicate"))
        (stated_option "HIST_IGNORE_SPACE" (exclusion "space_prefix"))
      ];
      strategy_names = {
        history = "history";
        completion = "completion";
        previous_command_match = "match_prev_cmd";
      };
      strategy_name = strategy: strategy_names.${strategy};
      key_map_lines = {
        emacs = "bindkey -e";
        vi = "bindkey -v";
      };
      inherit (stated_node.line_editor) key_map;
      completion_text =
        if framework == null then
          foreign_text "completion.zsh"
        else
          section true "framework.zsh"
            [ "@plugins@" ]
            [
              (concatStringsSep " " framework.plugins)
            ];
      replacements = {
        "@zsh@" = "${stated_settings.package}";
        "@suggestions@" =
          section (suggestions != null) "suggestions.zsh"
            [ "@zsh_autosuggestions@" "@strategies@" ]
            [
              "${zsh-autosuggestions}"
              (concatStringsSep " " (map strategy_name suggestions.strategies))
            ];
        "@completion@" = completion_text;
        "@history_size@" = optionalString (history.size != null) ''
          HISTSIZE="${toString history.size}"
          SAVEHIST="${toString history.size}"'';
        "@history_file@" =
          section (file != null) "history_file.zsh"
            [ "@history_file@" ]
            [ file ];
        "@highlighting_styles@" = optionalString (
          highlighting != null && palette != null
        ) (cymenixos.appearance.palette_text palette highlighting_template);
        "@history_options@" = concatStringsSep "\n" (map option_line history_options);
        "@options@" = concatStringsSep "\n" (map option_line stated_settings.options);
        "@key_map@" = optionalString (key_map != null) key_map_lines.${key_map};
        "@opening_initialization@" = stated_settings.initialization.opening;
        "@initializations@" = initialization_text "body" stated_values;
        "@body_initialization@" = stated_settings.initialization.body;
        "@aliases@" = concatStringsSep "\n" (map alias_line (attrNames aliases));
        "@highlighting@" =
          section (highlighting != null) "highlighting_source.zsh"
            [ "@zsh_syntax_highlighting@" "@highlighters@" ]
            [
              "${zsh-syntax-highlighting}"
              (concatStringsSep " " highlighting.highlighters)
            ];
        "@history_search@" =
          section (search != null) "history_search.zsh"
            [
              "@zsh_history_substring_search@"
              "@previous_match@"
              "@next_match@"
            ]
            [
              "${zsh-history-substring-search}"
              search.keys.previous_match
              search.keys.next_match
            ];
        "@closing_initializations@" = initialization_text "conclusion" stated_values;
      };
    in
    replaceStrings (attrNames replacements) (attrValues replacements) (
      foreign_text "zshrc"
    );
  shell_records =
    {
      flavor,
      alice ? { },
      user ? "alice",
    }:
    let
      assembly = fixture.machine { inherit flavor alice; };
      inherit (assembly.outcome) instances interfaces realizations;
      user_record =
        stated_record:
        take 2 stated_record.path == [
          "preferences"
          user
        ];
      offer_records =
        text:
        let
          realization = realizations.${text};
          offered_values = if realization == null then [ ] else realization.shell or [ ];
          offer_record = value: {
            inherit (instances.${text}) path;
            value = filling {
              type = cymenixos.linux.structures.channels.shell;
              inherit value;
            };
            aliases = { };
          };
          interface = interfaces.${text} or { };
          alias_records = optional (interface ? aliases) {
            inherit (instances.${text}) path;
            value = { };
            inherit (interface) aliases;
          };
        in
        map offer_record offered_values ++ alias_records;
      offers = filter user_record (concatMap offer_records (attrNames instances));
    in
    offers;
  text_source = text: "${writeText "zshrc" text}";
  line_presence = pattern: text: match "(.*\n)?${pattern}\n.*" text != null;
  run_command_line = pattern: instance_arguments: text: {
    source = run_command_source instance_arguments;
    line = line_presence pattern text;
  };
  expected_line = text: {
    source = text_source text;
    line = true;
  };
  zsh_text = run_command_text {
    records = shell_records { flavor = zsh_flavor; };
  };
  run_command_presence = pattern: line_presence pattern zsh_text;
  shell_node = filling {
    type = adapter.port.settings;
    value = { };
  };
  work.initialization = {
    body.z_shell = null;
    conclusion.z_shell = null;
  };
  record = name: aliases: {
    path = [ name ];
    value = work;
    inherit aliases;
  };
  role_terminal = stated_record: {
    name = head stated_record.path;
    value = {
      inherit (stated_record) aliases;
      application.command = head stated_record.path;
      default = false;
    };
  };
  role_dependencies = records: {
    applications = {
      terminal = listToAttrs (map role_terminal records);
      text.editors = { };
      files = {
        manager = { };
        remote_storage = { };
      };
      development.version_control.clients = { };
      package_manager = { };
    };
    multiplexer = { };
  };
  alias_outcome =
    settings: records:
    adapter.implementation {
      node = shell_node;
      settings = filling {
        type = adapter.settings;
        value = settings;
      };
      dependencies = role_dependencies records // {
        theme = null;
        realizations.shell = records;
      };
    };
  language_record = name: initialization: {
    path = [ name ];
    value = { inherit initialization; };
    aliases = { };
  };
  language_outcome = alias_outcome { };
  error_location = stated_error: {
    inherit (stated_error) variant path finding;
  };
  fish_records = [
    (language_record "prompt" {
      body = {
        friendly_interactive_shell = "fish_prompt";
        z_shell = null;
      };
      conclusion.z_shell = null;
    })
  ];
  bilingual_records = [
    (language_record "prompt" {
      body = {
        friendly_interactive_shell = "fish_prompt";
        z_shell = "zsh_prompt";
      };
      conclusion.z_shell = null;
    })
  ];
  bilingual_text = run_command_text { records = bilingual_records; };
  rival_records = [
    (record "first" { g = "lazygit"; })
    (record "second" { g = "git"; })
  ];
  alias_source =
    outcome: file_source ".config/zsh/.zshrc" outcome.interface.realization.home;
  tig_text = run_command_text {
    settings.aliases.g = "tig";
    records = rival_records;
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
  variable_name = variable: variable.name;
  offered_variable_names = map variable_name (
    session_variables realization_values
  );
  zsh_preference = settings: { session.shell.adapters.zsh = settings; };
  history_preference.session.shell.history.size = 500;
  alias_preference = zsh_preference { aliases.ll = "ls -l"; };
  prompt_flavor.session.shell = {
    adapter = "zsh";
    prompt.adapter = "starship";
  };
  multiplexer_flavor.session.shell = {
    adapter = "zsh";
    multiplexer.adapter = [ "herdr" ];
  };
  highlighting_settings.highlighting = { };
  theme_flavor = stated_flavor highlighting_settings { } // {
    appearance.theme.adapter = "catppuccin";
  };
  theme_text = run_command_text {
    settings = highlighting_settings;
    records = shell_records { flavor = theme_flavor; };
    palette = catppuccin_palette;
  };
  plain_theme_flavor = zsh_flavor // {
    appearance.theme.adapter = "catppuccin";
  };
  plain_theme_text = run_command_text {
    records = shell_records { flavor = plain_theme_flavor; };
    palette = catppuccin_palette;
  };
  style_presence =
    pattern: line_presence "ZSH_HIGHLIGHT_STYLES[[]${pattern}" theme_text;
  prompt_text = run_command_text {
    records = shell_records { flavor = prompt_flavor; };
  };
  multiplexer_text = run_command_text {
    records = shell_records { flavor = multiplexer_flavor; };
  };
  history_text = run_command_text {
    node.history.size = 500;
    records = shell_records {
      flavor = zsh_flavor;
      alice = history_preference;
    };
  };
  alias_preference_text = run_command_text {
    settings.aliases.ll = "ls -l";
    records = shell_records {
      flavor = zsh_flavor;
      alice = alias_preference;
    };
  };
  bob_text = run_command_text {
    records = shell_records {
      flavor = zsh_flavor;
      alice = history_preference;
      user = "bob";
    };
  };
  program_pattern = "/nix/store/[a-z0-9]+-zsh-[0-9.]+/bin/zsh";
  stated_flavor = settings: node: {
    session.shell = {
      adapter = "zsh";
      adapters.zsh = settings;
    }
    // node;
  };
  stated_lines =
    settings: node: patterns:
    let
      flavor = stated_flavor settings node;
      text = run_command_text {
        inherit settings node;
        records = shell_records { inherit flavor; };
      };
    in
    {
      outcome = {
        source = run_command_source { inherit flavor; };
        lines = map (pattern: line_presence pattern text) patterns;
      };
      expectation = {
        source = text_source text;
        lines = map (_: true) patterns;
      };
    };
  absent_lines =
    settings: node: patterns:
    let
      flavor = stated_flavor settings node;
      text = run_command_text {
        inherit settings node;
        records = shell_records { inherit flavor; };
      };
    in
    {
      outcome = {
        source = run_command_source { inherit flavor; };
        lines = map (pattern: line_presence pattern text) patterns;
      };
      expectation = {
        source = text_source text;
        lines = map (_: false) patterns;
      };
    };
  framework_settings.framework.plugins = [ "git" ];
  stated_instance =
    settings: shell_instance { flavor = stated_flavor settings { }; };
  stated_values = settings: home_values (stated_instance settings);
  environment_source =
    settings: file_source ".config/zsh/.zshenv" (stated_values settings);
  profile_source =
    settings: file_source ".config/zsh/.zprofile" (stated_values settings);
  environment_text =
    framework_text:
    replaceStrings [ "@framework_variables@" ] [ framework_text ] (
      foreign_text "zshenv"
    );
  framework_variables =
    replaceStrings
      [ "@oh_my_zsh@" ]
      [
        "${cymenixos.packages.oh-my-zsh}"
      ]
      (foreign_text "framework_variables.zsh");
  filled_history = filling {
    type = adapter.port.settings;
    value = { };
  };
  port_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = adapter.port.settings;
        inherit value;
      }
    );
  stated_case = name: lines: lines // { inherit name; };
in
[
  {
    name = "a machine whose flavor names zsh assembles without errors";
    outcome = map cymenixos.error.description zsh_instance.errors;
    expectation = [ ];
  }
  {
    name = "zsh writes its files in the home";
    outcome = entry_paths "files" realization_values;
    expectation = [
      ".zshenv"
      ".config/zsh/.zshenv"
      ".config/zsh/.zprofile"
      ".config/zsh/.zshrc"
    ];
  }
  {
    name = "zsh installs its program for its user";
    outcome = program_names realization_values;
    expectation = [ "zsh" ];
  }
  {
    name = "zsh creates no directory without a framework and a file of its history";
    outcome = entry_paths "directories" realization_values;
    expectation = [ ];
  }
  {
    name = "zsh creates the directories of its framework and of the file of its history";
    outcome = entry_paths "directories" (
      stated_values (
        framework_settings
        // {
          history.file = ".local/share/zsh/zsh_history";
        }
      )
    );
    expectation = [
      ".cache/oh-my-zsh"
      ".local/share/zsh"
    ];
  }
  {
    name = "zsh names no directory of the tool of another role in the session";
    outcome = session_variables realization_values;
    expectation = [ ];
  }
  {
    name = "zsh states no variable of its own by default";
    outcome = filled_settings.variables;
    expectation = [ ];
  }
  {
    name = "the interface of zsh states its package alone, whose main program is zsh";
    outcome = {
      package = match program_pattern "${interface.package}/bin/zsh";
      program = interface.package.meta.mainProgram;
      fields = attrNames interface;
    };
    expectation = {
      package = [ ];
      program = "zsh";
      fields = [ "package" ];
    };
  }
  {
    name = "a offer without a text in the language of zsh is an error at its provider";
    outcome = map error_location (language_outcome fish_records).errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "prompt"
          "initialization"
          "body"
        ];
        finding = "texts in friendly_interactive_shell";
      }
    ];
  }
  {
    name = "a offer with a text in zsh beside texts in other languages conforms";
    outcome = (language_outcome bilingual_records).errors;
    expectation = [ ];
  }
  {
    name = "zsh runs the text in its own language of every offer";
    outcome = {
      source = alias_source (language_outcome bilingual_records);
      line = line_presence "zsh_prompt" bilingual_text;
    };
    expectation = {
      source = text_source bilingual_text;
      line = true;
    };
  }
  {
    name = "zsh leaves the variable of a Wayland desktop to the desktop";
    outcome = elem "NIXOS_OZONE_WL" offered_variable_names;
    expectation = false;
  }
  {
    name = "the package of zsh is a derivation, never a text";
    outcome = settings_errors { package = "zsh"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the shell retains the history of zsh itself by default";
    outcome = filled_history.history;
    expectation = {
      size = null;
      scope = "session";
      exclusions = [ ];
    };
  }
  {
    name = "the shell retains the key map of zsh itself by default";
    outcome = filled_history.line_editor.key_map;
    expectation = null;
  }
  {
    name = "the size of the history is a number, never a text";
    outcome = port_errors { history.size = "long"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an exclusion of the history the shell does not know is refused";
    outcome = port_errors { history.exclusions = [ "everything" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a key map the shell does not know is refused";
    outcome = port_errors { line_editor.key_map = "nano"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a flat size of the history beside the history is refused";
    outcome = settings_errors { history_size = 10; };
    expectation = [ "field_excess" ];
  }
  {
    name = "zsh states the size of the history at its port alone";
    outcome = settings_errors { history.size = 10; };
    expectation = [ "field_excess" ];
  }
  {
    name = "zsh has no framework, suggestions, highlighting or search of the history by default";
    outcome = {
      inherit (filled_settings) framework suggestions highlighting;
      inherit (filled_settings.history) file search;
    };
    expectation = {
      framework = null;
      suggestions = null;
      highlighting = null;
      file = null;
      search = null;
    };
  }
  {
    name = "zsh brings no alias, no option and no initialization of its own";
    outcome = {
      inherit (filled_settings) aliases options initialization;
    };
    expectation = {
      aliases = { };
      options = [ ];
      initialization = {
        login = "";
        opening = "";
        body = "";
      };
    };
  }
  {
    name = "a stated framework loads no plugin by default";
    outcome =
      (filling {
        type = adapter.settings;
        value.framework = { };
      }).framework.plugins;
    expectation = [ ];
  }
  {
    name = "a strategy of the suggestions zsh does not know is refused";
    outcome = settings_errors { suggestions.strategies = [ "guess" ]; };
    expectation = [ "type_mismatch" ];
  }
  (stated_case "zsh without a framework initializes the completion of zsh itself"
    (stated_lines { } { } [ "compinit" ])
  )
  (stated_case "zsh without a framework neither loads oh-my-zsh nor names it" (
    absent_lines { } { } [
      "source [$]ZSH/oh-my-zsh.sh"
      "plugins=.*"
    ]
  ))
  {
    name = "zsh without a framework names no framework in its environment";
    outcome = environment_source { };
    expectation = "${writeText "zshenv" (environment_text "")}";
  }
  {
    name = "a stated framework reaches the environment of zsh";
    outcome = environment_source framework_settings;
    expectation = "${writeText "zshenv" (environment_text framework_variables)}";
  }
  (stated_case "the plugins of a stated framework reach the run commands" (
    stated_lines framework_settings { } [
      "plugins=[(]git[)]"
      "source [$]ZSH/oh-my-zsh.sh"
    ]
  ))
  (stated_case "stated suggestions reach the run commands with their strategies" (
    stated_lines {
      suggestions.strategies = [
        "history"
        "previous_command_match"
      ];
    } { } [ "ZSH_AUTOSUGGEST_STRATEGY=[(]history match_prev_cmd[)]" ]
  ))
  (stated_case
    "stated highlighting reaches the run commands with its highlighters"
    (
      stated_lines highlighting_settings { } [
        "ZSH_HIGHLIGHT_HIGHLIGHTERS=[(]main[)]"
      ]
    )
  )
  (stated_case "a stated search of the history binds its keys" (
    stated_lines { history.search = { }; } { } [
      "bindkey \"\\^\\[\\[A\" history-substring-search-up"
      "bindkey \"\\^\\[\\[B\" history-substring-search-down"
    ]
  ))
  (stated_case "a stated file of the history reaches the run commands" (
    stated_lines { history.file = ".local/share/zsh/zsh_history"; } { } [
      "HISTFILE=\"[$]HOME/.local/share/zsh/zsh_history\""
    ]
  ))
  (stated_case
    "the history of zsh stays in its session and retains every line by default"
    (
      stated_lines { } { } [
        "setopt NO_SHARE_HISTORY"
        "setopt NO_HIST_IGNORE_DUPS"
        "setopt NO_HIST_IGNORE_SPACE"
      ]
    )
  )
  (stated_case "a history of the account with exclusions reaches the run commands"
    (
      stated_lines { }
        {
          history = {
            scope = "account";
            exclusions = [
              "consecutive_duplicate"
              "space_prefix"
            ];
          };
        }
        [
          "setopt SHARE_HISTORY"
          "setopt HIST_IGNORE_DUPS"
          "setopt HIST_IGNORE_SPACE"
        ]
    )
  )
  (stated_case "zsh binds no key map of its own by default" (
    absent_lines { } { } [
      "bindkey -v"
      "bindkey -e"
    ]
  ))
  (stated_case "the key map of the line editor reaches the run commands" (
    stated_lines { } { line_editor.key_map = "vi"; } [ "bindkey -v" ]
  ))
  (stated_case "stated options of zsh reach the run commands" (
    stated_lines { options = [ "autocd" ]; } { } [ "setopt autocd" ]
  ))
  (stated_case
    "the opening and the body of the initialization reach the run commands"
    (
      stated_lines
        {
          initialization = {
            opening = "bindkey '^e' edit-command-line";
            body = "export PAGER=less";
          };
        }
        { }
        [
          "bindkey '\\^e' edit-command-line"
          "export PAGER=less"
        ]
    )
  )
  {
    name =
      "the profile of zsh reads the variables of the sessions of its account, then its login"
      + " initialization";
    outcome = profile_source { initialization.login = "export LESS=-R"; };
    expectation = "${writeText "zprofile" (
      ''
        if [ -r "$HOME/.config/zsh/environment" ]; then
          . "$HOME/.config/zsh/environment"
        fi
      ''
      + "export LESS=-R"
    )}";
  }
  {
    name = "zsh runs no program of another role and no path of one machine";
    outcome = {
      source = run_command_source { flavor = zsh_flavor; };
      lines = map run_command_presence [
        ".*nvim.*"
        ".*lfcd.*"
        ".*EXPLORER.*"
        ".*/mnt/raid.*"
      ];
    };
    expectation = {
      source = text_source zsh_text;
      lines = [
        false
        false
        false
        false
      ];
    };
  }
  {
    name = "two offers of one alias with different values are an error naming both";
    outcome =
      map cymenixos.error.description
        (alias_outcome { } rival_records).errors;
    expectation = [
      (
        "aliases.g: different values from applications.terminal.first"
        + " and applications.terminal.second"
      )
    ];
  }
  {
    name = "an alias of the settings of zsh wins over every offer";
    outcome = {
      inherit (alias_outcome { aliases.g = "tig"; } rival_records) errors;
      source = alias_source (alias_outcome { aliases.g = "tig"; } rival_records);
      line = line_presence "alias -- g='tig'" tig_text;
    };
    expectation = {
      errors = [ ];
      source = text_source tig_text;
      line = true;
    };
  }
  {
    name = "a variable of the session without its value misses a field";
    outcome = settings_errors { variables = [ { name = "EDITOR"; } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "the initialization of a prompt reaches the run commands of zsh";
    outcome = run_command_line ".*/bin/starship init zsh[)]\"" {
      flavor = prompt_flavor;
    } prompt_text;
    expectation = expected_line prompt_text;
  }
  {
    name = "the conclusion of a multiplexer reaches the run commands of zsh";
    outcome = run_command_line "tma[(][)] [{]" {
      flavor = multiplexer_flavor;
    } multiplexer_text;
    expectation = expected_line multiplexer_text;
  }
  {
    name = "the history alice prefers reaches the run commands of alice";
    outcome = run_command_line "HISTSIZE=\"500\"" {
      flavor = zsh_flavor;
      alice = history_preference;
    } history_text;
    expectation = expected_line history_text;
  }
  {
    name = "an alias alice prefers reaches the run commands of alice";
    outcome = run_command_line "alias -- ll='ls -l'" {
      flavor = zsh_flavor;
      alice = alias_preference;
    } alias_preference_text;
    expectation = expected_line alias_preference_text;
  }
  {
    name = "what alice prefers leaves the run commands of bob as they are";
    outcome = run_command_line "HISTSIZE=.*" {
      flavor = zsh_flavor;
      alice = history_preference;
      user = "bob";
    } bob_text;
    expectation = {
      source = text_source bob_text;
      line = false;
    };
  }
  {
    name = "the palette of the theme colors the stated highlighting of zsh";
    outcome = run_command_line "ZSH_HIGHLIGHT_STYLES[[]command[]]='fg=#a6da95'" {
      flavor = theme_flavor;
    } theme_text;
    expectation = expected_line theme_text;
  }
  {
    name = "the palette colors separators, options and the arguments of a command";
    outcome = {
      source = run_command_source { flavor = theme_flavor; };
      styles = map style_presence [
        "commandseparator[]]='fg=#ed8796'"
        "path_pathseparator[]]='fg=#ed8796,underline'"
        "double-hyphen-option[]]='fg=#eed49f'"
        "arg0[]]='fg=#cad3f5'"
      ];
    };
    expectation = {
      source = text_source theme_text;
      styles = [
        true
        true
        true
        true
      ];
    };
  }
  {
    name = "zsh states no style of the highlighting without a theme";
    outcome = run_command_line ".*ZSH_HIGHLIGHT_STYLES[[].*" {
      flavor = zsh_flavor;
    } zsh_text;
    expectation = {
      source = text_source zsh_text;
      line = false;
    };
  }
  {
    name = "zsh states no style of the highlighting without stated highlighting";
    outcome = run_command_line ".*ZSH_HIGHLIGHT_STYLES[[].*" {
      flavor = plain_theme_flavor;
    } plain_theme_text;
    expectation = {
      source = text_source plain_theme_text;
      line = false;
    };
  }
]
