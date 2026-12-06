{ cymenixos, platform, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    match
    readFile
    replaceStrings
    ;
  inherit (cymenixos.packages) writeText;
  inherit (cymenixos.appearance) palette_text;
  inherit (cymenixos)
    contribution
    filling
    type
    ;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    instance
    shell_work
    program_names
    entry_paths
    implementation_values
    file_source
    ;
  multiplexer_port = import ../.. { inherit cymenixos; };
  adapter =
    cymenixos.tree.nodes."flavors/session/shell/multiplexer".adapters.herdr;
  herdr_instance =
    settings:
    instance {
      key = "shell.multiplexer";
      scope = "session";
      flavor.session.shell = {
        adapter = "zsh";
        multiplexer = {
          adapter = "herdr";
          adapters.herdr = settings;
        };
      };
    };
  herdr = herdr_instance { };
  themed_flavor = {
    session.shell = {
      adapter = "zsh";
      multiplexer.adapter = "herdr";
    };
    appearance.theme.adapter = "catppuccin";
  };
  themed_herdr = instance {
    key = "shell.multiplexer";
    scope = "session";
    flavor = themed_flavor;
  };
  theme_instance = instance {
    key = "appearance.theme";
    scope = null;
    flavor = themed_flavor;
  };
  theme_interface = theme_instance.interface;
  configuration_path = ".config/herdr/config.toml";
  configuration_source =
    outcome: file_source configuration_path outcome.contributions;
  foreign_configuration = readFile ../foreign_code/config.toml;
  theme_template = readFile ../foreign_code/theme.toml;
  theme_text = palette_text theme_interface.palette (
    replaceStrings [ "@theme_name@" ] [ "catppuccin" ] theme_template
  );
  themed_configuration = foreign_configuration + theme_text;
  text_source = text: "${writeText "config.toml" text}";
  theme_value = pattern: text: match ".*${pattern}.*" text;
  inherit (herdr) contributions;
  work = shell_work contributions;
  step_name = step: step.name;
  step_names =
    settings:
    let
      herdr_outcome = herdr_instance settings;
      steps = contribution.values [
        "activation"
        "steps"
      ] herdr_outcome.contributions;
    in
    map step_name steps;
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
  label_work = filling {
    type = multiplexer_port.reception.structure;
    value.labels = [ account_label ];
  };
  label_outcome = adapter.implementation {
    settings = filled_settings;
    dependencies.theme = null;
    contributions = [ label_work ];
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
    name = "herdr places its configuration in the home";
    outcome = entry_paths "files" contributions;
    expectation = [ ".config/herdr/config.toml" ];
  }
  {
    name = "herdr installs itself and its list of sessions for its user";
    outcome = program_names contributions;
    expectation = [
      "herdr"
      "herdr-ls"
    ];
  }
  {
    name = "herdr keeps its sessions and its machines across a boot";
    outcome = contribution.values [
      "persistence"
      "directories"
    ] contributions;
    expectation = [
      ".config/herdr"
      ".local/state/herdr"
    ];
  }
  {
    name = "herdr gives the shell the alias of its list of sessions";
    outcome = attrNames work.aliases;
    expectation = [ "tls" ];
  }
  {
    name = "herdr concludes the initialization of zsh and adds no body";
    outcome = {
      conclusion = work.initialization.conclusion.zsh != null;
      inherit (work.initialization) body;
    };
    expectation = {
      conclusion = true;
      body.zsh = null;
    };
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
    name = "herdr runs no step without a machine";
    outcome = step_names { };
    expectation = [ ];
  }
  {
    name = "herdr registers its machines in a step of the activation";
    outcome = step_names {
      machines = [
        "nexo"
        "oro"
      ];
    };
    expectation = [ "herdr_machines" ];
  }
  {
    name = "the package of herdr has the patch that attaches a tab";
    outcome = map baseNameOf (filled_settings.package.patches or [ ]);
    expectation = [ "attach_tab.patch" ];
  }
  {
    name = "a label another role contributes becomes a command of its name";
    outcome = label_programs;
    expectation = [
      "herdr"
      "herdr-ls"
      "claude-account-label"
    ];
  }
  {
    name = "herdr without a theme of its user names no theme of its own";
    outcome = {
      source = configuration_source herdr;
      theme = theme_value "([[]theme).*" foreign_configuration;
    };
    expectation = {
      source = text_source foreign_configuration;
      theme = null;
    };
  }
  {
    name = "the palette of the theme of its user colors herdr";
    outcome = {
      source = configuration_source themed_herdr;
      name = theme_value "\n[[]theme[]]\nname = \"([^\"]*)\"\n" theme_text;
      accent = theme_value "\naccent = \"([^\"]*)\"\n" theme_text;
      panel = theme_value "\npanel_bg = \"([^\"]*)\"\n" theme_text;
      error = theme_value "\nred = \"([^\"]*)\"\n" theme_text;
    };
    expectation = {
      source = text_source themed_configuration;
      name = [ "catppuccin" ];
      accent = [ "#8aadf4" ];
      panel = [ "#24273a" ];
      error = [ "#ed8796" ];
    };
  }
]
