{ cymenixos, platform }:
let
  inherit (cymenixos) contribution packages type;
  inherit (cymenixos.appearance) palette_text;
  inherit (builtins)
    head
    match
    readFile
    replaceStrings
    ;
  inherit (packages) writeText;
  fixture = import ../../../../../../tests/fixture {
    inherit cymenixos platform;
  };
  inherit (fixture) instance program_names entry_paths;
  key = "development.version_control.clients.daily_client";
  port_node =
    cymenixos.tree.nodes."flavors/applications/development/version_control/clients";
  adapter = port_node.adapters.lazygit;
  version_control = {
    adapter = "git";
    clients.daily_client.adapter = "lazygit";
  };
  plain_instance = instance {
    applications.development = { inherit version_control; };
    inherit key;
  };
  themed_instance = instance {
    applications.development = { inherit version_control; };
    flavor.appearance.theme.adapter = "catppuccin";
    inherit key;
  };
  exception_instance = instance {
    applications.development.version_control = version_control // {
      clients.daily_client = {
        adapter = "lazygit";
        appearance.theme.palette.accent = "#102030";
      };
    };
    flavor.appearance.theme.adapter = "catppuccin";
    inherit key;
  };
  inherit (fixture) shell_work;
  command_pattern = "/nix/store/[a-z0-9]+-lazygit-[0-9.]+/bin/lazygit";
  session_variables = contribution.values [
    "session"
    "variables"
  ];
  variable_name = variable: variable.name;
  variable_value = variable: variable.value;
  variable_names =
    contributions: map variable_name (session_variables contributions);
  variable_values =
    contributions: map variable_value (session_variables contributions);
  variable_pattern = "/nix/store/[^,]+-theme[.]yml,/home/alice/[.]config/lazygit/config[.]yml";
  theme_template = readFile ../foreign_code/theme.yml;
  border_pattern = ".*\n    activeBorderColor:\n      - '([^']*)'\n.*";
  border_placeholder = match border_pattern theme_template;
  theme_machine = fixture.machine {
    flavor.appearance.theme.adapter = "catppuccin";
  };
  theme_path = "preferences.alice.flavors.console.appearance.theme";
  theme_palette = theme_machine.outcome.interfaces.${theme_path}.palette;
  exception_palette = theme_palette // {
    accent = "#102030";
  };
  configuration_variable =
    palette:
    let
      theme_file = writeText "theme.yml" (palette_text palette theme_template);
    in
    "${theme_file},/home/alice/.config/lazygit/config.yml";
  configuration_value = contributions: head (variable_values contributions);
  template = readFile ../foreign_code/config.yml;
  comparison_program = "${packages.difftastic}";
  configuration_text =
    replaceStrings [ "@difftastic@" ] [ comparison_program ]
      template;
  configuration_file = "${writeText "config.yml" configuration_text}";
  settings_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a flavor with lazygit as a client assembles without an error";
    outcome = plain_instance.errors;
    expectation = [ ];
  }
  {
    name = "lazygit is a program of the person";
    outcome = program_names plain_instance.contributions;
    expectation = [ "lazygit" ];
  }
  {
    name = "lazygit places its configuration in the home";
    outcome = entry_paths "files" plain_instance.contributions;
    expectation = [ ".config/lazygit/config.yml" ];
  }
  {
    name = "lazygit offers its program as the command of its application";
    outcome = {
      command = match command_pattern plain_instance.interface.application.command;
      inherit (plain_instance.interface.application) desktop_entry media_types;
    };
    expectation = {
      command = [ ];
      desktop_entry = null;
      media_types = [ ];
    };
  }
  {
    name = "lazygit gives the shell the alias g";
    outcome = (shell_work plain_instance.contributions).aliases;
    expectation.g = "lazygit";
  }
  {
    name = "control and g run lazygit through its alias in every zsh";
    outcome = (shell_work plain_instance.contributions).initialization.body.zsh;
    expectation = "bindkey -s '^g' 'g\\n'\n";
  }
  {
    name = "lazygit sets no variable of the session without a theme";
    outcome = variable_names plain_instance.contributions;
    expectation = [ ];
  }
  {
    name = "a theme names its file and that of lazygit in the session";
    outcome = {
      names = variable_names themed_instance.contributions;
      value = match variable_pattern (
        head (variable_values themed_instance.contributions)
      );
    };
    expectation = {
      names = [ "LG_CONFIG_FILE" ];
      value = [ ];
    };
  }
  {
    name = "the accent of the palette colors the border of the active panel";
    outcome = {
      variable = configuration_value themed_instance.contributions;
      placeholder = border_placeholder;
      inherit (theme_palette) accent;
    };
    expectation = {
      variable = configuration_variable theme_palette;
      placeholder = [ "@accent@" ];
      accent = "#8aadf4";
    };
  }
  {
    name = "the exception of the appearance of the client wins over the theme";
    outcome = configuration_value exception_instance.contributions;
    expectation = configuration_variable exception_palette;
  }
  {
    name = "the configuration of lazygit states no color of its own";
    outcome = {
      source = fixture.file_source ".config/lazygit/config.yml" plain_instance.contributions;
      theme = match ".*theme:.*" template;
    };
    expectation = {
      source = configuration_file;
      theme = null;
    };
  }
  {
    name = "a package of lazygit is a derivation, never a text";
    outcome = settings_errors { packages.client = "lazygit"; };
    expectation = [ "type_mismatch" ];
  }
]
