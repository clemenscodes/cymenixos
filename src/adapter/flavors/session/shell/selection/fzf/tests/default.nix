{ cymenixos, platform, ... }:
let
  inherit (builtins) baseNameOf head match;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    instance
    shell_work
    program_names
    session_variables
    ;
  fzf_shell = {
    adapter = "zsh";
    selection.adapter = [ "fzf" ];
  };
  fzf_instance =
    settings:
    instance {
      key = "shell.selection.adapters.fzf";
      scope = "session";
      flavor.session.shell = fzf_shell // {
        selection = fzf_shell.selection // {
          adapters.fzf = settings;
        };
      };
    };
  fzf = fzf_instance { };
  integration_instance = fzf_instance {
    integrations = [
      "key_bindings"
      "completion"
    ];
  };
  option_instance = fzf_instance { options = [ "--height 40%" ]; };
  fzf_directory = "${cymenixos.packages.fzf}/share/fzf";
  inherit (fzf) contributions;
  work = shell_work contributions;
  theme_instance = instance {
    key = "shell.selection.adapters.fzf";
    scope = "session";
    flavor = {
      session.shell = fzf_shell;
      appearance.theme.adapter = "catppuccin";
    };
  };
  theme_variables = session_variables theme_instance.contributions;
  variable_name = variable: variable.name;
  default_instance = instance {
    key = "shell.selection.adapters.fzf";
    scope = "session";
    flavor.session.shell = fzf_shell // {
      selection = fzf_shell.selection // {
        default_selector = "fzf";
      };
    };
  };
  inherit (fzf.interface) pickers;
  color_text = (head theme_variables).value;
  color_presence = pattern: match pattern color_text != null;
in
[
  {
    name = "a machine whose shell selects with fzf assembles without errors";
    outcome = map cymenixos.error.description fzf.errors;
    expectation = [ ];
  }
  {
    name = "fzf installs its program for its user";
    outcome = program_names contributions;
    expectation = [ "fzf" ];
  }
  {
    name = "fzf sources none of its scripts of zsh by default";
    outcome = work.initialization.body.zsh;
    expectation = null;
  }
  {
    name = "the stated integrations of fzf reach the body of the initialization of zsh";
    outcome =
      (shell_work integration_instance.contributions).initialization.body.zsh;
    expectation = ''
      if [[ $options[zle] = on ]]; then
        source ${fzf_directory}/key-bindings.zsh
        source ${fzf_directory}/completion.zsh
      fi
    '';
  }
  {
    name = "the stated options of fzf reach its variable without a theme";
    outcome = session_variables option_instance.contributions;
    expectation = [
      {
        name = "FZF_DEFAULT_OPTS";
        value = "--height 40%";
        separator = null;
      }
    ];
  }
  {
    name = "fzf sets no variable of the session without a theme";
    outcome = session_variables contributions;
    expectation = [ ];
  }
  {
    name = "fzf colors its interface through one variable with a theme";
    outcome = map variable_name theme_variables;
    expectation = [ "FZF_DEFAULT_OPTS" ];
  }
  {
    name = "fzf takes the background and the accent of the palette";
    outcome = {
      background = color_presence ".*bg:#24273a,.*";
      accent = color_presence ".*prompt:#8aadf4.*";
    };
    expectation = {
      background = true;
      accent = true;
    };
  }
  {
    name = "fzf offers a picker of files and a picker of lines";
    outcome = {
      files = baseNameOf pickers.files;
      lines = baseNameOf pickers.lines;
    };
    expectation = {
      files = "fzf-files";
      lines = "fzf-lines";
    };
  }
  {
    name = "fzf is no default tool of selection where the node names none";
    outcome = fzf.interface.default;
    expectation = false;
  }
  {
    name = "fzf is the default tool of selection where the node names it";
    outcome = default_instance.interface.default;
    expectation = true;
  }
]
