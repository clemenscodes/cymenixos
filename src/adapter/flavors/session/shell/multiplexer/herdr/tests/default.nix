{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (builtins)
    attrNames
    baseNameOf
    match
    readFile
    ;
  inherit (cymenixos.packages) lib writeText;
  inherit (lib) recursiveUpdate;
  inherit (cymenixos.appearance) palette_text;
  inherit (cymenixos)
    filling
    type
    ;
  offered_values =
    stated_instance:
    let
      inherit (stated_instance) realization;
      channel_values =
        structure: values:
        map (
          value:
          filling {
            type = structure;
            inherit value;
          }
        ) values;
      shell_structure = cymenixos.linux.structures.channels.shell;
      home_structure = cymenixos.linux.structures.channels.home;
    in
    channel_values shell_structure realization.shell
    ++ channel_values home_structure realization.home;
  implementation_values =
    outcome:
    outcome.interface.realization.shell ++ outcome.interface.realization.home;
  inherit (fixture)
    instance
    shell_work
    shell_languages
    program_names
    entry_paths
    file_source
    ;
  multiplexer_port = import ../.. { inherit cymenixos; };
  adapter =
    cymenixos.tree.nodes."flavors/session/shell/multiplexer".adapters.herdr;
  multiplexer_instance =
    node: settings:
    instance {
      key = "shell.multiplexer.adapters.herdr";
      scope = "session";
      flavor.session.shell = {
        adapter = "zsh";
        multiplexer = {
          adapter = [ "herdr" ];
          adapters.herdr = settings;
        }
        // node;
      };
    };
  herdr_instance = multiplexer_instance { };
  stated_configuration = ''
    onboarding = false
  '';
  configured_herdr = herdr_instance { configuration = stated_configuration; };
  attached_herdr = multiplexer_instance {
    automatic_attachment = true;
  } { };
  attached_work = shell_work (offered_values attached_herdr);
  closing_initialization = readFile ../foreign_code/closing_initialization.zsh;
  attachment = readFile ../foreign_code/attachment.zsh;
  herdr = herdr_instance { };
  themed_flavor = {
    session.shell = {
      adapter = "zsh";
      multiplexer.adapter = [ "herdr" ];
    };
    appearance.theme.adapter = "catppuccin";
  };
  themed_herdr = instance {
    key = "shell.multiplexer.adapters.herdr";
    scope = "session";
    flavor = themed_flavor;
  };
  excepted_flavor =
    theme_exception:
    themed_flavor
    // {
      session.shell = themed_flavor.session.shell // {
        multiplexer = themed_flavor.session.shell.multiplexer // {
          appearance.theme = theme_exception;
        };
      };
    };
  excepted_herdr =
    theme_exception:
    instance {
      key = "shell.multiplexer.adapters.herdr";
      scope = "session";
      flavor = excepted_flavor theme_exception;
    };
  foreign_palette = {
    accent = "#102030";
    surface = "#203040";
    hint = "#607080";
    terminal = {
      regular_colors = {
        blue = "#304050";
        cyan = "#506070";
      };
      tabs.focus = "#405060";
      borders.rest = "#708090";
    };
  };
  foreign_herdr = excepted_herdr { palette = foreign_palette; };
  foreign_theme_palette = recursiveUpdate theme_interface.palette foreign_palette;
  foreign_text = palette_text foreign_theme_palette theme_template;
  declined_herdr = excepted_herdr null;
  unthemed_exception = multiplexer_instance {
    appearance.theme.palette.accent = "#102030";
  } { };
  theme_instance = instance {
    key = "appearance.theme";
    scope = null;
    flavor = themed_flavor;
  };
  theme_interface = theme_instance.interface;
  configuration_path = ".config/herdr/config.toml";
  configuration_source =
    outcome: file_source configuration_path (offered_values outcome);
  theme_template = readFile ../foreign_code/theme.toml;
  theme_text = palette_text theme_interface.palette theme_template;
  themed_configuration = theme_text;
  text_source = text: "${writeText "config.toml" text}";
  theme_value = pattern: text: match ".*${pattern}.*" text;
  custom_value = key: text: theme_value "\n${key} = \"([^\"]*)\"\n" text;
  realization_values = offered_values herdr;
  work = shell_work realization_values;
  program_name = invocation: baseNameOf invocation.program;
  activation_program_names =
    settings:
    let
      herdr_outcome = herdr_instance settings;
      invocations = cymenixos.linux.field_values [
        "activation"
      ] (offered_values herdr_outcome);
    in
    map program_name invocations;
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
  account_label = {
    name = "claude-account-label";
    agent = "claude";
    program = "/bin/claude-account";
  };
  label_outcome = adapter.implementation {
    node = filling {
      type = multiplexer_port.settings;
      value = { };
    };
    settings = filled_settings;
    dependencies = {
      theme = null;
      assistants.claude_code = {
        agent_server = null;
        labels = [ account_label ];
      };
    };
  };
  label_programs = program_names (implementation_values label_outcome);
in
[
  {
    name = "a machine whose shell multiplexes with herdr assembles";
    outcome = map cymenixos.error.description herdr.errors;
    expectation = [ ];
  }
  {
    name = "herdr writes its configuration in the home";
    outcome = entry_paths "files" realization_values;
    expectation = [ ".config/herdr/config.toml" ];
  }
  {
    name = "herdr installs itself and its list of sessions for its user";
    outcome = program_names realization_values;
    expectation = [
      "herdr"
      "herdr-ls"
    ];
  }
  {
    name = "herdr retains its sessions and its machines across a boot";
    outcome = cymenixos.linux.field_values [
      "persistence"
      "directories"
    ] realization_values;
    expectation = [
      ".config/herdr"
      ".local/state/herdr"
    ];
  }
  {
    name = "herdr gives the shell the alias of its list of sessions";
    outcome = attrNames herdr.interface.aliases;
    expectation = [ "tls" ];
  }
  {
    name = "herdr concludes the initialization of zsh and adds no body";
    outcome = {
      conclusion = work.initialization.conclusion.z_shell != null;
      body = shell_languages work.initialization.body;
    };
    expectation = {
      conclusion = true;
      body = [ ];
    };
  }
  {
    name = "herdr leaves a graphical terminal to the shell by default";
    outcome = work.initialization.conclusion.z_shell;
    expectation = closing_initialization;
  }
  {
    name = "an automatic attachment makes a graphical terminal attach herdr";
    outcome = attached_work.initialization.conclusion.z_shell;
    expectation = closing_initialization + attachment;
  }
  {
    name = "herdr states no configuration of its own by default";
    outcome = filled_settings.configuration;
    expectation = "";
  }
  {
    name = "the configuration an account states reaches the file of herdr";
    outcome = configuration_source configured_herdr;
    expectation = text_source stated_configuration;
  }
  {
    name = "herdr registers no machine by default";
    outcome = filled_settings.machines;
    expectation = [ ];
  }
  {
    name = "a machine of herdr is a text, never a number";
    outcome = settings_errors { machines = [ 7 ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "herdr runs no invocation without a machine";
    outcome = activation_program_names { };
    expectation = [ ];
  }
  {
    name = "herdr registers its machines in an invocation of the activation";
    outcome = activation_program_names {
      machines = [
        "nexo"
        "oro"
      ];
    };
    expectation = [ "herdr-machines" ];
  }
  {
    name = "a label another role offers becomes a command of its name";
    outcome = label_programs;
    expectation = [
      "herdr"
      "herdr-ls"
      "claude-account-label"
    ];
  }
  {
    name = "herdr without a theme of its user names no theme of its own";
    outcome = configuration_source herdr;
    expectation = text_source "";
  }
  {
    name = "the palette of the theme of its user colors herdr and names no theme of herdr";
    outcome = {
      source = configuration_source themed_herdr;
      name = theme_value "(\nname = )" theme_text;
      accent = theme_value "\naccent = \"([^\"]*)\"\n" theme_text;
      panel = theme_value "\npanel_bg = \"([^\"]*)\"\n" theme_text;
      error = theme_value "\nred = \"([^\"]*)\"\n" theme_text;
    };
    expectation = {
      source = text_source themed_configuration;
      name = null;
      accent = [ "#8aadf4" ];
      panel = [ "#24273a" ];
      error = [ "#ed8796" ];
    };
  }
  {
    name = "every color herdr knows comes from the palette, so no theme of herdr shows";
    outcome = theme_value "(@[a-z_]*@)" theme_text;
    expectation = null;
  }
  {
    name = "every color of herdr comes from the color of the palette of its meaning";
    outcome = map (key: custom_value key theme_text) [
      "blue"
      "mauve"
      "overlay0"
      "overlay1"
      "peach"
      "subtext0"
      "surface_dim"
      "teal"
    ];
    expectation = [
      [ "#8aadf4" ]
      [ "#c6a0f6" ]
      [ "#6e738d" ]
      [ "#8087a2" ]
      null
      [ "#b8c0e0" ]
      [ "#1e2030" ]
      [ "#8bd5ca" ]
    ];
  }
  {
    name = "a palette of the exception reaches the file of herdr";
    outcome = configuration_source foreign_herdr;
    expectation = text_source foreign_text;
  }
  {
    name = "every color the palette of the exception states colors herdr";
    outcome = map (key: custom_value key foreign_text) [
      "accent"
      "surface_dim"
      "blue"
      "mauve"
      "teal"
      "overlay1"
      "overlay0"
    ];
    expectation = [
      [ "#102030" ]
      [ "#203040" ]
      [ "#304050" ]
      [ "#405060" ]
      [ "#506070" ]
      [ "#607080" ]
      [ "#708090" ]
    ];
  }
  {
    name = "the absence of the theme in the exception retains the colors of herdr";
    outcome = {
      errors = map cymenixos.error.description declined_herdr.errors;
      source = configuration_source declined_herdr;
    };
    expectation = {
      errors = [ ];
      source = text_source "";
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
