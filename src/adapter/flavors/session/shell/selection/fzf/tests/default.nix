{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (builtins)
    baseNameOf
    head
    match
    readFile
    replaceStrings
    storeDir
    ;
  offered_values =
    stated_instance:
    let
      inherit (stated_instance) realization;
      channel_values =
        structure: values:
        map (
          value:
          cymenixos.filling {
            type = structure;
            inherit value;
          }
        ) values;
      shell_structure = cymenixos.linux.structures.channels.shell;
      home_structure = cymenixos.linux.structures.channels.home;
    in
    channel_values shell_structure (realization.shell or [ ])
    ++ channel_values home_structure realization.home;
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
  realization_values = offered_values fzf;
  work = shell_work realization_values;
  theme_instance = instance {
    key = "shell.selection.adapters.fzf";
    scope = "session";
    flavor = {
      session.shell = fzf_shell;
      appearance.theme.adapter = "catppuccin";
    };
  };
  theme_variables = session_variables (offered_values theme_instance);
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
  searching_instance = instance {
    key = "shell.selection.adapters.fzf";
    scope = "session";
    applications.text.search.adapter = [ "ripgrep" ];
    flavor.session.shell = fzf_shell;
  };
  inherit (searching_instance.interface) pickers;
  searching_machine = fixture.machine {
    applications.text.search.adapter = [ "ripgrep" ];
    flavor.session.shell = fzf_shell;
  };
  search_key = "preferences.alice.flavors.console.applications.text.search.adapters.ripgrep";
  line_listing = searching_machine.outcome.interfaces.${search_key}.line_listing;
  inherit (cymenixos.packages) coreutils writeShellApplication;
  fzf_package = cymenixos.packages.fzf;
  expected_line_picker = writeShellApplication {
    name = "fzf-lines";
    runtimeInputs = [
      fzf_package
      coreutils
    ];
    text = replaceStrings [ "@line_listing@" ] [ line_listing ] (
      readFile ../line_picker.sh
    );
  };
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
    outcome = program_names realization_values;
    expectation = [ "fzf" ];
  }
  {
    name = "fzf sources none of its scripts of zsh by default";
    outcome = work.initialization.body.z_shell;
    expectation = null;
  }
  {
    name = "the stated integrations of fzf reach the body of the initialization of zsh";
    outcome =
      (shell_work (offered_values integration_instance)).initialization.body.z_shell;
    expectation = ''
      if [[ $options[zle] = on ]]; then
        source ${fzf_directory}/key-bindings.zsh
        source ${fzf_directory}/completion.zsh
      fi
    '';
  }
  {
    name = "the stated options of fzf reach its variable without a theme";
    outcome = session_variables (offered_values option_instance);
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
    outcome = session_variables realization_values;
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
    name = "fzf offers a picker of files and a picker of lines where the account has a search";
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
    name = "fzf offers no picker of lines where the account has no search";
    outcome = fzf.interface.pickers.lines;
    expectation = null;
  }
  {
    name = "the picker of lines of fzf lists the lines through the search of the account";
    outcome = pickers.lines;
    expectation = "${expected_line_picker}/bin/fzf-lines";
  }
  {
    name = "fzf offers its own program";
    outcome =
      match "${storeDir}/[^/]*-fzf-[^/]*/bin/fzf" fzf.interface.program != null;
    expectation = true;
  }
  {
    name = "fzf is no default tool of selection where the node names none";
    outcome = fzf.interface.default_selector;
    expectation = false;
  }
  {
    name = "fzf is the default tool of selection where the node names it";
    outcome = default_instance.interface.default_selector;
    expectation = true;
  }
]
