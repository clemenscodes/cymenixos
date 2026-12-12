{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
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
    prompt = { };
  };
  rendering = cymenixos.process.invocation "/bin/starship" [ "prompt" ];
  hierarchy_value =
    program_directories:
    let
      outcome = adapter.implementation {
        inherit settings;
        node = plain_node // {
          inherit program_directories;
        };
        dependencies.prompt = null;
      };
    in
    (elemAt outcome.contributions 0).value;
  plain = hierarchy_value [ ];
  directed = hierarchy_value [ "/opt/bin" ];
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
      exception ? { },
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
        dependencies = { inherit prompt; };
      };
      text_value = (elemAt text_outcome.contributions 0).value;
    in
    head (match "text:(.*)" (file_source text_value "/etc/zshrc"));
  run_commands_text = history: prompt_text { inherit history; };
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
    name = "zsh contributes to the hierarchy alone";
    outcome =
      map (contribution: concatStringsSep "." contribution.receiver.path)
        (adapter.implementation {
          inherit settings;
          node = plain_node;
          dependencies.prompt = null;
        }).contributions;
    expectation = [ "flavors.base.hierarchy" ];
  }
  {
    name = "zsh and the completions of Nix are programs of the hierarchy";
    outcome = map (program: (parseDrvName program.name).name) plain.programs;
    expectation = [
      "zsh"
      "nix-zsh-completions"
    ];
  }
  {
    name = "zsh places its four files below the etc of the flavor";
    outcome = map (file: file.path) plain.configuration_files;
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
      baseNameOf (file_source plain "/etc/zprofile")
    );
    expectation = [ ];
  }
  {
    name = "a program directory changes the file zshenv";
    outcome = file_source plain "/etc/zshenv" == file_source directed "/etc/zshenv";
    expectation = false;
  }
  {
    name = "a program directory leaves the file zshrc as it is";
    outcome = file_source plain "/etc/zshrc" == file_source directed "/etc/zshrc";
    expectation = true;
  }
  {
    name = "zsh keeps the history of zsh itself by default";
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
    name = "without a prompt of the flavor the file zshrc keeps the prompt suse";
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
    name = "the absence of the prompt in the shell keeps the prompt suse";
    outcome = prompt_lines (prompt_text {
      prompt = { inherit rendering; };
      exception.presence = "absence";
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
]
