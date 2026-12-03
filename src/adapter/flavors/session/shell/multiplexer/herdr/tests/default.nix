{ cymenixos, platform, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    match
    readFile
    ;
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
  themed_herdr = instance {
    key = "shell.multiplexer";
    scope = "session";
    flavor = {
      session.shell = {
        adapter = "zsh";
        multiplexer.adapter = "herdr";
      };
      appearance.theme.adapter = "catppuccin";
    };
  };
  configuration_path = ".config/herdr/config.toml";
  configuration_text =
    outcome: readFile (file_source configuration_path outcome.contributions);
  theme_value =
    pattern: outcome: match ".*${pattern}.*" (configuration_text outcome);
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
    outcome = theme_value "([[]theme).*" herdr;
    expectation = null;
  }
  {
    name = "the palette of the theme of its user colors herdr";
    outcome = {
      name = theme_value "\n[[]theme[]]\nname = \"([^\"]*)\"\n" themed_herdr;
      accent = theme_value "\naccent = \"([^\"]*)\"\n" themed_herdr;
      panel = theme_value "\npanel_bg = \"([^\"]*)\"\n" themed_herdr;
      error = theme_value "\nred = \"([^\"]*)\"\n" themed_herdr;
    };
    expectation = {
      name = [ "catppuccin" ];
      accent = [ "#8aadf4" ];
      panel = [ "#24273a" ];
      error = [ "#ed8796" ];
    };
  }
]
