{ cymenixos, platform, ... }:
let
  inherit (builtins)
    attrNames
    attrValues
    concatMap
    concatStringsSep
    elem
    filter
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
  fixture = import ../../../../tests/fixture { inherit cymenixos platform; };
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
  inherit (zsh_instance) contributions interface;
  run_command_source =
    instance_arguments:
    let
      run_command_instance = shell_instance instance_arguments;
    in
    file_source ".config/zsh/.zshrc" run_command_instance.contributions;
  run_command_template = readFile ../foreign_code/zshrc;
  highlighting_template = readFile ../foreign_code/highlighting.zsh;
  quotation = text: "'${replaceStrings [ "'" ] [ "'\\''" ] text}'";
  language_texts =
    part: stated_work:
    let
      text = stated_work.initialization.${part}.zsh or null;
    in
    optional (text != null) text;
  initialization_text =
    part: stated_contributions:
    concatStringsSep "\n" (concatMap (language_texts part) stated_contributions);
  record_aliases = stated_record: aliases: aliases // stated_record.value.aliases;
  catppuccin =
    cymenixos.tree.nodes."flavors/appearance/theme".adapters.catppuccin;
  catppuccin_settings = filling {
    type = catppuccin.settings;
    value = { };
  };
  catppuccin_palette =
    (catppuccin.implementation { settings = catppuccin_settings; })
    .interface.palette;
  run_command_text =
    {
      settings ? { },
      records ? [ ],
      palette ? null,
    }:
    let
      stated_settings = filling {
        type = adapter.settings;
        value = settings;
      };
      stated_contributions = map (stated_record: stated_record.value) records;
      aliases = foldr record_aliases { } records // stated_settings.aliases;
      alias_line = name: "alias -- ${name}=${quotation aliases.${name}}";
      replacements = {
        "@zsh@" = "${stated_settings.package}";
        "@zsh_autosuggestions@" = "${zsh-autosuggestions}";
        "@plugins@" = concatStringsSep " " stated_settings.plugins;
        "@history_size@" = toString stated_settings.history.size;
        "@highlighting_styles@" = optionalString (palette != null) (
          cymenixos.appearance.palette_text palette highlighting_template
        );
        "@initializations@" = initialization_text "body" stated_contributions;
        "@closing_initializations@" =
          initialization_text "conclusion" stated_contributions;
        "@initialization@" = stated_settings.initialization;
        "@aliases@" = concatStringsSep "\n" (map alias_line (attrNames aliases));
        "@zsh_syntax_highlighting@" = "${zsh-syntax-highlighting}";
        "@zsh_history_substring_search@" = "${zsh-history-substring-search}";
      };
    in
    replaceStrings (attrNames replacements) (attrValues replacements)
      run_command_template;
  shell_records =
    {
      flavor,
      alice ? { },
      user ? "alice",
    }:
    let
      assembly = fixture.machine { inherit flavor alice; };
      shell_record =
        stated_record:
        stated_record.receiver_path == [
          "flavors"
          "session"
          "shell"
        ]
        &&
          take 2 stated_record.path == [
            "preferences"
            user
          ];
    in
    filter shell_record assembly.outcome.contribution_records;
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
  work = aliases: {
    inherit aliases;
    initialization = {
      body.zsh = null;
      conclusion.zsh = null;
    };
  };
  record = name: aliases: {
    path = [ name ];
    value = work aliases;
  };
  alias_outcome =
    settings: records:
    adapter.implementation {
      node = shell_node;
      settings = filling {
        type = adapter.settings;
        value = settings;
      };
      dependencies.theme = null;
      contributions = map (stated_record: stated_record.value) records;
      contribution_records = records;
    };
  rival_records = [
    (record "first" { g = "lazygit"; })
    (record "second" { g = "git"; })
  ];
  alias_source =
    outcome:
    file_source ".config/zsh/.zshrc" (fixture.implementation_values outcome);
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
  contributed_variable_names = map variable_name (
    session_variables contributions
  );
  zsh_preference = settings: { session.shell.adapters.zsh = settings; };
  history_preference = zsh_preference { history.size = 500; };
  alias_preference = zsh_preference { aliases.ll = "ls -l"; };
  prompt_flavor.session.shell = {
    adapter = "zsh";
    prompt.adapter = "starship";
  };
  multiplexer_flavor.session.shell = {
    adapter = "zsh";
    multiplexer.adapter = [ "herdr" ];
  };
  theme_flavor = zsh_flavor // {
    appearance.theme.adapter = "catppuccin";
  };
  theme_text = run_command_text {
    records = shell_records { flavor = theme_flavor; };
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
    settings.history.size = 500;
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
in
[
  {
    name = "a machine whose flavor names zsh assembles without errors";
    outcome = map cymenixos.error.description zsh_instance.errors;
    expectation = [ ];
  }
  {
    name = "zsh places its files in the home";
    outcome = entry_paths "files" contributions;
    expectation = [
      ".zshenv"
      ".config/zsh/.zshenv"
      ".config/zsh/.zprofile"
      ".config/zsh/.zshrc"
    ];
  }
  {
    name = "zsh installs its program for its user";
    outcome = program_names contributions;
    expectation = [ "zsh" ];
  }
  {
    name = "zsh creates the directories of its cache and its history";
    outcome = entry_paths "directories" contributions;
    expectation = [
      ".cache/oh-my-zsh"
      ".local/share/zsh"
    ];
  }
  {
    name = "zsh names no directory of the tool of another role in the session";
    outcome = session_variables contributions;
    expectation = [ ];
  }
  {
    name = "zsh states no variable of its own by default";
    outcome = filled_settings.variables;
    expectation = [ ];
  }
  {
    name = "the login shell of zsh is its place below /usr/bin, never a path of the store";
    outcome = {
      inherit (interface) login_path;
      package = match program_pattern "${interface.package}/bin/zsh";
      fields = attrNames interface;
    };
    expectation = {
      login_path = "/usr/bin/zsh";
      package = [ ];
      fields = [
        "login_path"
        "package"
      ];
    };
  }
  {
    name = "zsh leaves the variable of a Wayland desktop to the desktop";
    outcome = elem "NIXOS_OZONE_WL" contributed_variable_names;
    expectation = false;
  }
  {
    name = "the package of zsh is a derivation, never a text";
    outcome = settings_errors { package = "zsh"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "zsh keeps ten thousand entries of history by default";
    outcome = filled_settings.history.size;
    expectation = 10000;
  }
  {
    name = "the size of the history is a number, never a text";
    outcome = settings_errors { history.size = "long"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a flat size of the history beside the history is refused";
    outcome = settings_errors { history_size = 10; };
    expectation = [ "field_excess" ];
  }
  {
    name = "zsh loads four plugins of oh-my-zsh by default";
    outcome = filled_settings.plugins;
    expectation = [
      "git"
      "git-flow"
      "colored-man-pages"
      "colorize"
    ];
  }
  {
    name = "zsh brings aliases of its own and none of another role or machine";
    outcome = attrNames filled_settings.aliases;
    expectation = [
      "dec"
      "hex"
      "ls"
      "sudo"
    ];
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
    name = "two contributions of one alias with different values are an error naming both";
    outcome =
      map cymenixos.error.description
        (alias_outcome { } rival_records).errors;
    expectation = [
      "aliases.g: different values from first and second"
    ];
  }
  {
    name = "an alias of the settings of zsh wins over every contribution";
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
    outcome = run_command_line "HISTSIZE=\"10000\"" {
      flavor = zsh_flavor;
      alice = history_preference;
      user = "bob";
    } bob_text;
    expectation = expected_line bob_text;
  }
  {
    name = "the palette of the theme colors the highlighting of zsh";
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
]
