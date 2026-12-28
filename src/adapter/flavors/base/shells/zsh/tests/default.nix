{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    elemAt
    filter
    head
    match
    map
    parseDrvName
    ;
  inherit (cymenixos) filling type;
  adapter = cymenixos.tree.nodes."flavors/base/shells".adapters.zsh;
  settings = filling {
    type = adapter.settings;
    value = { };
  };
  plain_node = {
    program_directories = [ ];
    prompt = true;
  };
  rendering = cymenixos.process.invocation "/bin/starship" [ "prompt" ];
  root_value =
    program_directories:
    let
      outcome = adapter.implementation {
        inherit settings;
        node = plain_node // {
          inherit program_directories;
        };
        dependencies = {
          prompt = null;
          realizations.shells = [ ];
        };
      };
    in
    head outcome.interface.realization.root;
  plain_root = root_value [ ];
  directed_root = root_value [ "/opt/bin" ];
  file_source =
    value: path:
    let
      matching = filter (file: file.path == path) value.configuration_files;
    in
    (elemAt matching 0).source;
  text_file = name: text: {
    inherit name text;
    outPath = "text:${text}";
  };
  text_adapter = import ../. {
    cymenixos = cymenixos // {
      packages = cymenixos.packages // {
        writeText = text_file;
      };
    };
  };
  prompt_text =
    {
      history ? { },
      prompt ? null,
      exception ? true,
      shell_values ? [ ],
    }:
    let
      text_outcome = text_adapter.implementation {
        settings = filling {
          type = adapter.settings;
          value = { inherit history; };
        };
        node = plain_node // {
          prompt = exception;
        };
        dependencies = {
          inherit prompt;
          realizations.shells = map (value: {
            path = [ "applications" ];
            entry_names = { };
            inherit value;
          }) shell_values;
        };
      };
      text_value = head text_outcome.interface.realization.root;
    in
    head (match "text:(.*)" (file_source text_value "/etc/zshrc"));
  run_commands_text = history: prompt_text { inherit history; };
  terminal_lines =
    shell_values:
    match ".*\n# Setup custom interactive shell init stuff.\n([^\n]*)\n.*"
      (prompt_text {
        inherit shell_values;
      });
  prompt_lines =
    text:
    match ".*\n# a lot of different prompt variables.\n([^\n]*\n[^\n]*)\n.*" text;
  settings_errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
in
[
  {
    name = "zsh uses the package zsh by default";
    outcome = (parseDrvName settings.package.name).name;
    expectation = "zsh";
  }
  {
    name = "a package that is text is no setting of zsh";
    outcome = settings_errors { package = "zsh"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "zsh offers the channel root alone";
    outcome = {
      inherit (adapter) realizations;
      channels =
        attrNames
          (adapter.implementation {
            inherit settings;
            node = plain_node;
            dependencies.prompt = null;
          }).interface.realization;
    };
    expectation = {
      realizations = [ "root" ];
      channels = [ "root" ];
    };
  }
  {
    name =
      "zsh alone is a program of the root, and the completions of another tool come from"
      + " the adapter of that tool";
    outcome = map (program: (parseDrvName program.name).name) plain_root.programs;
    expectation = [ "zsh" ];
  }
  {
    name = "zsh writes its four files below the etc of the flavor";
    outcome = map (file: file.path) plain_root.configuration_files;
    expectation = [
      "/etc/zshenv"
      "/etc/zprofile"
      "/etc/zshrc"
      "/etc/zinputrc"
    ];
  }
  {
    name = "the file zprofile is the file of the foreign code";
    outcome = match "[a-z0-9]+-zprofile" (
      baseNameOf (file_source plain_root "/etc/zprofile")
    );
    expectation = [ ];
  }
  {
    name = "a program directory changes the file zshenv";
    outcome =
      file_source plain_root "/etc/zshenv" == file_source directed_root "/etc/zshenv";
    expectation = false;
  }
  {
    name = "a program directory leaves the file zshrc as it is";
    outcome =
      file_source plain_root "/etc/zshrc" == file_source directed_root "/etc/zshrc";
    expectation = true;
  }
  {
    name = "zsh retains the history of zsh itself by default";
    outcome = {
      inherit (settings) history;
      history_lines = match ".*(SAVEHIST|HISTSIZE|HISTFILE)=.*" (
        run_commands_text { }
      );
    };
    expectation = {
      history = {
        size = null;
        file = null;
      };
      history_lines = null;
    };
  }
  {
    name = "a declared history reaches the file zshrc";
    outcome =
      match
        (
          ".*\n# Don't export these, [^\n]*\n"
          + "SAVEHIST=2000\nHISTSIZE=2000\nHISTFILE=\\$HOME/.zsh_history\n\n.*"
        )
        (run_commands_text {
          size = 2000;
          file = "$HOME/.zsh_history";
        });
    expectation = [ ];
  }
  {
    name = "without a prompt of the flavor the file zshrc retains the prompt suse";
    outcome = prompt_lines (prompt_text { });
    expectation = [
      "autoload -U promptinit && promptinit && prompt suse && setopt prompt_sp\n"
    ];
  }
  {
    name = "the rendering of the prompt of the flavor becomes the prompt of the file zshrc";
    outcome = prompt_lines (prompt_text {
      prompt = { inherit rendering; };
    });
    expectation = [
      "setopt prompt_subst prompt_sp\nPROMPT='$(/bin/starship prompt)'"
    ];
  }
  {
    name = "the absence of the prompt in the shell retains the prompt suse";
    outcome = prompt_lines (prompt_text {
      prompt = { inherit rendering; };
      exception = false;
    });
    expectation = [
      "autoload -U promptinit && promptinit && prompt suse && setopt prompt_sp\n"
    ];
  }
  {
    name = "a size of the history that is text is a type mismatch";
    outcome = settings_errors { history.size = "2000"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name =
      "every terminal variable the shell receives names the terminal of the shell once, and"
      + " zsh names no variable of another tool by itself";
    outcome = {
      offer_lines = terminal_lines [
        { terminal_variables = [ "GPG_TTY" ]; }
        { terminal_variables = [ "GPG_TTY" ]; }
      ];
      absence_lines = terminal_lines [ ];
    };
    expectation = {
      offer_lines = [ "export GPG_TTY=$(tty)" ];
      absence_lines = [ "" ];
    };
  }
]
