{ cymenixos, platform, ... }:
let
  inherit (builtins)
    attrNames
    elem
    match
    readFile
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
  run_commands =
    instance_arguments:
    let
      run_command_instance = shell_instance instance_arguments;
    in
    readFile (file_source ".config/zsh/.zshrc" run_command_instance.contributions);
  line_presence = pattern: text: match "(.*\n)?${pattern}\n.*" text != null;
  run_command_presence = pattern: line_presence pattern zsh_run_commands;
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
  alias_text =
    outcome:
    readFile (
      file_source ".config/zsh/.zshrc" (fixture.implementation_values outcome)
    );
  zsh_run_commands = run_commands { flavor = zsh_flavor; };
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
    multiplexer.adapter = "herdr";
  };
  theme_flavor = zsh_flavor // {
    appearance.theme.adapter = "catppuccin";
  };
  themed_run_commands = run_commands { flavor = theme_flavor; };
  style_presence =
    pattern: line_presence "ZSH_HIGHLIGHT_STYLES[[]${pattern}" themed_run_commands;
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
    outcome = map run_command_presence [
      ".*nvim.*"
      ".*lfcd.*"
      ".*EXPLORER.*"
      ".*/mnt/raid.*"
    ];
    expectation = [
      false
      false
      false
      false
    ];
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
      line = line_presence "alias -- g='tig'" (
        alias_text (alias_outcome { aliases.g = "tig"; } rival_records)
      );
    };
    expectation = {
      errors = [ ];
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
    outcome = line_presence ".*/bin/starship init zsh[)]\"" (run_commands {
      flavor = prompt_flavor;
    });
    expectation = true;
  }
  {
    name = "the conclusion of a multiplexer reaches the run commands of zsh";
    outcome = line_presence "tma[(][)] [{]" (run_commands {
      flavor = multiplexer_flavor;
    });
    expectation = true;
  }
  {
    name = "the history alice prefers reaches the run commands of alice";
    outcome = line_presence "HISTSIZE=\"500\"" (run_commands {
      flavor = zsh_flavor;
      alice = history_preference;
    });
    expectation = true;
  }
  {
    name = "an alias alice prefers reaches the run commands of alice";
    outcome = line_presence "alias -- ll='ls -l'" (run_commands {
      flavor = zsh_flavor;
      alice = alias_preference;
    });
    expectation = true;
  }
  {
    name = "what alice prefers leaves the run commands of bob as they are";
    outcome = line_presence "HISTSIZE=\"10000\"" (run_commands {
      flavor = zsh_flavor;
      alice = history_preference;
      user = "bob";
    });
    expectation = true;
  }
  {
    name = "the palette of the theme colors the highlighting of zsh";
    outcome =
      line_presence "ZSH_HIGHLIGHT_STYLES[[]command[]]='fg=#a6da95'"
        (run_commands {
          flavor = theme_flavor;
        });
    expectation = true;
  }
  {
    name = "the palette colors separators, options and the arguments of a command";
    outcome = map style_presence [
      "commandseparator[]]='fg=#ed8796'"
      "path_pathseparator[]]='fg=#ed8796,underline'"
      "double-hyphen-option[]]='fg=#eed49f'"
      "arg0[]]='fg=#cad3f5'"
    ];
    expectation = [
      true
      true
      true
      true
    ];
  }
  {
    name = "zsh states no style of the highlighting without a theme";
    outcome = line_presence ".*ZSH_HIGHLIGHT_STYLES[[].*" zsh_run_commands;
    expectation = false;
  }
]
