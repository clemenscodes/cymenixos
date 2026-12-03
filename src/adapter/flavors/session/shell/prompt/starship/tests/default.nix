{ cymenixos, platform, ... }:
let
  inherit (builtins) attrNames match readFile;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    instance
    machine
    shell_work
    program_names
    entry_paths
    session_variables
    file_source
    ;
  starship_shell = {
    adapter = "zsh";
    prompt.adapter = "starship";
  };
  starship_instance =
    flavor:
    instance {
      key = "shell.prompt";
      scope = "session";
      inherit flavor;
    };
  starship = starship_instance { session.shell = starship_shell; };
  inherit (starship) contributions interface;
  work = shell_work contributions;
  program_pattern = "/nix/store/[a-z0-9]+-starship-[0-9.]+/bin/starship";
  argument_text = argument: argument.text;
  configuration_path = ".config/starship.toml";
  palette_colors =
    stated_contributions:
    let
      table = "[[]palettes.appearance[]]";
      colors = "accent = \"([^\"]*)\"\nerror = \"([^\"]*)\"";
    in
    match ".*palette = \"appearance\"\n.*\n${table}\n${colors}\n.*" (
      readFile (file_source configuration_path stated_contributions)
    );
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
    user: preference_machine.outcome.contributions ? ${prompt_path user};
in
[
  {
    name = "a machine whose shell shows starship assembles without errors";
    outcome = map cymenixos.error.description starship.errors;
    expectation = [ ];
  }
  {
    name = "starship places its configuration in the home";
    outcome = entry_paths "files" contributions;
    expectation = [ configuration_path ];
  }
  {
    name = "starship installs its program for its user";
    outcome = program_names contributions;
    expectation = [ "starship" ];
  }
  {
    name = "starship names its configuration by its path in the home in the session";
    outcome = session_variables contributions;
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
    outcome = attrNames work.initialization.body;
    expectation = [ "zsh" ];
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
    outcome = palette_colors contributions;
    expectation = [
      "purple"
      "red"
    ];
  }
  {
    name = "starship colors its prompt from the palette of the theme";
    outcome = palette_colors theme_instance.contributions;
    expectation = [
      "#8aadf4"
      "#ed8796"
    ];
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
