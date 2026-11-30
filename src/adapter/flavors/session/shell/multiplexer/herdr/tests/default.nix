{ core, platform }:
let
  inherit (builtins) attrNames baseNameOf;
  inherit (core.module_system) contribution filling type;
  fixture = import ../../../../../tests/fixture { inherit core platform; };
  inherit (fixture)
    instance
    shell_work
    program_names
    entry_paths
    implementation_values
    ;
  multiplexer_port = import ../.. { inherit core; };
  adapter =
    platform.tree.nodes."flavors/session/shell/multiplexer".adapters.herdr;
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
    contributions = [ label_work ];
  };
  label_programs = program_names (implementation_values label_outcome);
in
[
  {
    name = "a machine whose shell multiplexes with herdr assembles";
    outcome = map core.error.description herdr.errors;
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
]
