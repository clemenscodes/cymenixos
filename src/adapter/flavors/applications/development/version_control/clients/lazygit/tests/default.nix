{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) packages type;
  inherit (cymenixos.appearance) palette_text;
  inherit (builtins)
    head
    match
    readFile
    replaceStrings
    ;
  inherit (packages) writeText;
  inherit (fixture) instance program_names entry_paths;
  key = "development.version_control.clients.adapters.lazygit";
  port_node =
    cymenixos.tree.nodes."flavors/applications/development/version_control/clients";
  adapter = port_node.adapters.lazygit;
  version_control = {
    adapter = [ "git" ];
    clients.adapter = [ "lazygit" ];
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
      clients = {
        adapter = [ "lazygit" ];
        appearance.theme.palette.accent = "#102030";
      };
    };
    flavor.appearance.theme.adapter = "catppuccin";
    inherit key;
  };
  inherit (fixture) shell_work;
  shell_instance = instance {
    applications.development.version_control = version_control // {
      clients = {
        adapter = [ "lazygit" ];
        adapters.lazygit.shell = {
          aliases = [ "g" ];
          bindings."^g" = "g";
        };
      };
    };
    inherit key;
  };
  plain_shell = shell_work plain_instance.realization.shell;
  command_pattern = "/nix/store/[a-z0-9]+-lazygit-[0-9.]+/bin/lazygit";
  session_variables = cymenixos.linux.field_values [
    "session"
    "variables"
  ];
  variable_name = variable: variable.name;
  variable_value = variable: variable.value;
  variable_names = homes: map variable_name (session_variables homes);
  variable_values = homes: map variable_value (session_variables homes);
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
  configuration_value = homes: head (variable_values homes);
  template = readFile ../foreign_code/config.yml;
  comparison_program = "${packages.difftastic}";
  configuration_source =
    {
      date ? "02 Jan 06",
      time ? "3:04PM",
      glyphs ? "",
    }:
    let
      configuration_text =
        replaceStrings
          [
            "@difftastic@"
            "@time_format@"
            "@short_time_format@"
            "@nerd_fonts_version@"
          ]
          [
            comparison_program
            date
            time
            glyphs
          ]
          template;
    in
    "${writeText "config.yml" configuration_text}";
  configuration_file = configuration_source { };
  clients_instance =
    {
      clients ? { },
      flavor,
    }:
    instance {
      applications.development.version_control = version_control // {
        clients = {
          adapter = [ "lazygit" ];
        }
        // clients;
      };
      inherit flavor key;
    };
  stated_source =
    arguments:
    fixture.file_source ".config/lazygit/config.yml" (clients_instance arguments)
    .realization.home;
  region_flavor = clock: {
    region = {
      adapter = "glibc";
      language = "de_DE.UTF-8";
      inherit clock;
    };
  };
  nerd_flavor.appearance.fonts.monospace.adapter = "iosevka_nerd_font";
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
    name = "lazygit is a program of the account";
    outcome = program_names plain_instance.realization.home;
    expectation = [ "lazygit" ];
  }
  {
    name = "lazygit writes its configuration in the home";
    outcome = entry_paths "files" plain_instance.realization.home;
    expectation = [ ".config/lazygit/config.yml" ];
  }
  {
    name = "lazygit offers its program as the command of its application";
    outcome = {
      command = match command_pattern plain_instance.interface.application.command;
      inherit (plain_instance.interface.application) media_types;
      naming = plain_instance.realization ? applications;
    };
    expectation = {
      command = [ ];
      media_types = [ ];
      naming = false;
    };
  }
  {
    name = "lazygit gives the shell no alias and no key by default";
    outcome = {
      inherit (plain_instance.interface) aliases;
      initialization = plain_shell.initialization.body.z_shell or null;
    };
    expectation = {
      aliases = { };
      initialization = null;
    };
  }
  {
    name = "lazygit gives the shell the alias it declares, such as g";
    outcome = shell_instance.interface.aliases;
    expectation.g = "lazygit";
  }
  {
    name = "a declared binding of control and g runs lazygit through its alias in every zsh";
    outcome =
      (shell_work shell_instance.realization.shell).initialization.body.z_shell;
    expectation = "bindkey -s '^g' 'g\\n'\n";
  }
  {
    name = "lazygit sets no variable of the session without a theme";
    outcome = variable_names plain_instance.realization.home;
    expectation = [ ];
  }
  {
    name = "a theme names its file and that of lazygit in the session";
    outcome = {
      names = variable_names themed_instance.realization.home;
      value = match variable_pattern (
        head (variable_values themed_instance.realization.home)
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
      variable = configuration_value themed_instance.realization.home;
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
    outcome = configuration_value exception_instance.realization.home;
    expectation = configuration_variable exception_palette;
  }
  {
    name = "the configuration of lazygit states no color of its own";
    outcome = {
      source = fixture.file_source ".config/lazygit/config.yml" plain_instance.realization.home;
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
  {
    name = "a region without a clock retains the clock of lazygit";
    outcome = stated_source { flavor = region_flavor { }; };
    expectation = configuration_file;
  }
  {
    name = "the hour cycle of the region reaches the short time of lazygit";
    outcome = stated_source {
      flavor = region_flavor { hour_cycle = "twenty_four_hour_cycle"; };
    };
    expectation = configuration_source { time = "15:04"; };
  }
  {
    name = "the patterns of the clock of the region reach both times of lazygit";
    outcome = stated_source {
      flavor = region_flavor {
        hour_cycle = "twelve_hour_cycle";
        patterns = {
          date = "%d.%m.%Y";
          time = "%H:%M";
        };
      };
    };
    expectation = configuration_source {
      date = "02.01.2006";
      time = "15:04";
    };
  }
  {
    name = "the exception of the region of the clients wins over the region";
    outcome = map stated_source [
      {
        flavor = region_flavor { hour_cycle = "twenty_four_hour_cycle"; };
        clients.region.clock.hour_cycle = "twelve_hour_cycle";
      }
      {
        flavor = region_flavor { hour_cycle = "twenty_four_hour_cycle"; };
        clients.region = null;
      }
    ];
    expectation = [
      configuration_file
      configuration_file
    ];
  }
  {
    name = "a monospace font with icons turns on the glyphs of Nerd Fonts";
    outcome = stated_source { flavor = nerd_flavor; };
    expectation = configuration_source { glyphs = "3"; };
  }
  {
    name = "a declined monospace font retains lazygit without glyphs of Nerd Fonts";
    outcome = stated_source {
      flavor = nerd_flavor;
      clients.appearance.fonts.monospace = null;
    };
    expectation = configuration_file;
  }
]
