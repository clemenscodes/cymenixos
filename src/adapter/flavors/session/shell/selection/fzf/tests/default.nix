{ cymenixos, platform, ... }:
let
  inherit (builtins) attrNames head match;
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
  fzf = instance {
    key = "shell.selection.adapters.fzf";
    scope = "session";
    flavor.session.shell = fzf_shell;
  };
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
    name = "fzf binds its keys in the body of the initialization of zsh";
    outcome = attrNames work.initialization.body;
    expectation = [ "zsh" ];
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
]
