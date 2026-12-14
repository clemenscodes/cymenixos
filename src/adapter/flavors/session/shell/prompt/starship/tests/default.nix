{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (builtins)
    match
    readFile
    replaceStrings
    ;
  inherit (cymenixos.packages) writeText;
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
    machine
    shell_work
    shell_languages
    program_names
    entry_paths
    session_variables
    file_source
    ;
  starship_shell = {
    adapter = "zsh";
    prompt = {
      adapter = "starship";
    };
  };
  starship_instance =
    flavor:
    instance {
      key = "shell.prompt";
      scope = "session";
      inherit flavor;
    };
  starship = starship_instance { session.shell = starship_shell; };
  inherit (starship) interface;
  realization_values = offered_values starship;
  work = shell_work realization_values;
  program_pattern = "/nix/store/[a-z0-9]+-starship-[0-9.]+/bin/starship";
  argument_text = argument: argument.text;
  configuration_path = ".config/starship.toml";
  configuration_template = readFile ../foreign_code/starship.toml;
  terminal_palette = readFile ../foreign_code/terminal_palette.toml;
  palette_template = readFile ../foreign_code/palette.toml;
  theme_palette =
    replaceStrings
      [ "@accent@" "@error@" "@highlight@" "@success@" "@warning@" ]
      [ "#8aadf4" "#ed8796" "#f4dbd6" "#a6da95" "#eed49f" ]
      palette_template;
  configuration_file =
    configuration: palette:
    let
      configuration_text =
        replaceStrings [ "@configuration@" "@palettes@" ] [ configuration palette ]
          configuration_template;
    in
    "${writeText "starship.toml" configuration_text}";
  stated_configuration = ''
    add_newline = false
  '';
  stated_instance = starship_instance {
    session.shell = starship_shell // {
      prompt = starship_shell.prompt // {
        adapters.starship.configuration = stated_configuration;
      };
    };
  };
  filled_settings = cymenixos.filling {
    type = adapter.settings;
    value = { };
  };
  adapter = cymenixos.tree.nodes."flavors/session/shell/prompt".adapters.starship;
  configuration_source =
    stated_values: file_source configuration_path stated_values;
  theme_instance = starship_instance {
    session.shell = starship_shell;
    appearance.theme.adapter = "catppuccin";
  };
  preference_machine = machine {
    flavor.session.shell.adapter = "zsh";
    alice.session.shell.prompt.adapter = "starship";
  };
  prompt_key = "flavors.console.session.shell.prompt";
  prompt_path = user: "preferences.${user}.${prompt_key}";
  prompt_presence =
    user: preference_machine.outcome.realizations ? ${prompt_path user};
in
[
  {
    name = "a machine whose shell shows starship assembles without errors";
    outcome = map cymenixos.error.description starship.errors;
    expectation = [ ];
  }
  {
    name = "starship places its configuration in the home";
    outcome = entry_paths "files" realization_values;
    expectation = [ configuration_path ];
  }
  {
    name = "starship installs its program for its user";
    outcome = program_names realization_values;
    expectation = [ "starship" ];
  }
  {
    name = "starship names its configuration by its path in the home in the session";
    outcome = session_variables realization_values;
    expectation = [
      {
        name = "STARSHIP_CONFIG";
        value = "/home/alice/.config/starship.toml";
        separator = null;
      }
    ];
  }
  {
    name = "starship starts in the body of the initialization of zsh";
    outcome = shell_languages work.initialization.body;
    expectation = [ "z_shell" ];
  }
  {
    name = "starship renders the prompt as the program starship with prompt";
    outcome = {
      program = match program_pattern interface.rendering.program;
      arguments = map argument_text interface.rendering.arguments;
    };
    expectation = {
      program = [ ];
      arguments = [ "prompt" ];
    };
  }
  {
    name = "starship colors its prompt from the colors of the terminal without a theme";
    outcome = configuration_source realization_values;
    expectation = configuration_file "" terminal_palette;
  }
  {
    name = "starship colors its prompt from the palette of the theme";
    outcome = configuration_source (offered_values theme_instance);
    expectation = configuration_file "" theme_palette;
  }
  {
    name = "starship states no configuration of its own by default";
    outcome = filled_settings.configuration;
    expectation = "";
  }
  {
    name = "the configuration an account states reaches the file of starship";
    outcome = configuration_source (offered_values stated_instance);
    expectation = configuration_file stated_configuration terminal_palette;
  }
  {
    name = "starship runs the package of the platform by default";
    outcome = filled_settings.package.pname;
    expectation = "starship";
  }
  {
    name = "starship shows for alice alone where alice alone prefers it";
    outcome = {
      alice = prompt_presence "alice";
      bob = prompt_presence "bob";
    };
    expectation = {
      alice = true;
      bob = false;
    };
  }
]
