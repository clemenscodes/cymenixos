{ cymenixos, platform, ... }:
let
  inherit (builtins) baseNameOf match readFile;
  inherit (cymenixos.packages) lib writeText;
  inherit (lib) recursiveUpdate;
  inherit (cymenixos.appearance) palette_text;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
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
    appearance.theme.presence = "absence";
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
    outcome = program_names television.contributions;
    expectation = [ "television" ];
  }
  {
    name = "television sets no variable of the session";
    outcome = session_variables television.contributions;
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
    name = "television is no default tool of selection where the node names none";
    outcome = television.interface.default;
    expectation = false;
  }
  {
    name = "television is the default tool of selection where the node names it";
    outcome = default_instance.interface.default;
    expectation = true;
  }
  {
    name = "television places no configuration without a theme of its user";
    outcome = entry_paths "files" television.contributions;
    expectation = [ ];
  }
  {
    name = "the palette of the theme of its user colors television";
    outcome = {
      errors = map cymenixos.error.description themed_television.errors;
      source = file_source configuration_path themed_television.contributions;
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
    outcome = file_source configuration_path foreign_television.contributions;
    expectation = text_source foreign_text;
  }
  {
    name = "the absence of the theme in the exception keeps the colors of television";
    outcome = {
      errors = map cymenixos.error.description declined_television.errors;
      files = entry_paths "files" declined_television.contributions;
    };
    expectation = {
      errors = [ ];
      files = [ ];
    };
  }
  {
    name = "an exception without a theme of the person is an error of its concern";
    outcome = map (stated_error: stated_error.variant) unthemed_exception.errors;
    expectation = [
      "concern_absence"
      "concern_absence"
    ];
  }
]
