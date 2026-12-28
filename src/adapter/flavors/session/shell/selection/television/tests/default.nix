{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (builtins)
    baseNameOf
    match
    readFile
    storeDir
    ;
  inherit (cymenixos.packages) lib writeText;
  inherit (lib) recursiveUpdate;
  inherit (cymenixos.appearance) palette_text;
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
    program_names
    session_variables
    entry_paths
    file_source
    ;
  television_shell = {
    adapter = "zsh";
    selection.adapter = [ "television" ];
  };
  television_instance =
    selection:
    instance {
      key = "shell.selection.adapters.television";
      scope = "session";
      flavor.session.shell = television_shell // {
        selection = television_shell.selection // selection;
      };
    };
  television = television_instance { };
  default_instance = television_instance { default_selector = "television"; };
  inherit (television.interface) pickers;
  themed_flavor = exception: {
    session.shell = television_shell // {
      selection = television_shell.selection // exception;
    };
    appearance.theme.adapter = "catppuccin";
  };
  themed_instance =
    exception:
    instance {
      key = "shell.selection.adapters.television";
      scope = "session";
      flavor = themed_flavor exception;
    };
  themed_television = themed_instance { };
  theme_instance = instance {
    key = "appearance.theme";
    scope = null;
    flavor = themed_flavor { };
  };
  theme_palette = theme_instance.interface.palette;
  configuration_template = readFile ../foreign_code/config.toml;
  configuration_path = ".config/television/config.toml";
  text_source = text: "${writeText "config.toml" text}";
  themed_text = palette_text theme_palette configuration_template;
  foreign_palette.accent = "#102030";
  foreign_television = themed_instance {
    appearance.theme.palette = foreign_palette;
  };
  foreign_theme_palette = recursiveUpdate theme_palette foreign_palette;
  foreign_text = palette_text foreign_theme_palette configuration_template;
  declined_television = themed_instance {
    appearance.theme = null;
  };
  unthemed_exception = television_instance {
    appearance.theme.palette = foreign_palette;
  };
  theme_value = pattern: text: match ".*${pattern}.*" text;
in
[
  {
    name = "a machine whose shell selects with television assembles without errors";
    outcome = map cymenixos.error.description television.errors;
    expectation = [ ];
  }
  {
    name = "television installs its program for its user";
    outcome = program_names (offered_values television);
    expectation = [ "television" ];
  }
  {
    name = "television sets no variable of the session";
    outcome = session_variables (offered_values television);
    expectation = [ ];
  }
  {
    name = "television offers a picker of files and a picker of lines";
    outcome = {
      files = baseNameOf pickers.files;
      lines = baseNameOf pickers.lines;
    };
    expectation = {
      files = "television-files";
      lines = "television-lines";
    };
  }
  {
    name = "television offers its own program";
    outcome =
      match "${storeDir}/[^/]*-television-[^/]*/bin/tv" television.interface.program
      != null;
    expectation = true;
  }
  {
    name = "television is no default tool of selection where the node names none";
    outcome = television.interface.default_selector;
    expectation = false;
  }
  {
    name = "television is the default tool of selection where the node names it";
    outcome = default_instance.interface.default_selector;
    expectation = true;
  }
  {
    name = "television writes no configuration without a theme of its user";
    outcome = entry_paths "files" (offered_values television);
    expectation = [ ];
  }
  {
    name = "the palette of the theme of its user colors television";
    outcome = {
      errors = map cymenixos.error.description themed_television.errors;
      source = file_source configuration_path (offered_values themed_television);
      background = theme_value "\nbackground = \"([^\"]*)\"\n" themed_text;
      match = theme_value "\nmatch_fg = \"([^\"]*)\"\n" themed_text;
    };
    expectation = {
      errors = [ ];
      source = text_source themed_text;
      background = [ "#24273a" ];
      match = [ "#8aadf4" ];
    };
  }
  {
    name = "every color television knows comes from the palette";
    outcome = theme_value "(@[a-z_]*@)" themed_text;
    expectation = null;
  }
  {
    name = "a palette of the exception reaches the configuration of television";
    outcome = file_source configuration_path (offered_values foreign_television);
    expectation = text_source foreign_text;
  }
  {
    name = "the absence of the theme in the exception retains the colors of television";
    outcome = {
      errors = map cymenixos.error.description declined_television.errors;
      files = entry_paths "files" (offered_values declined_television);
    };
    expectation = {
      errors = [ ];
      files = [ ];
    };
  }
  {
    name = "an exception without a theme of the account is an error of its concern";
    outcome = map (stated_error: stated_error.variant) unthemed_exception.errors;
    expectation = [
      "concern_absence"
      "concern_absence"
    ];
  }
]
