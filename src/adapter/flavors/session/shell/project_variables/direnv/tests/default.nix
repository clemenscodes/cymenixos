{ cymenixos, platform, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos)
    contribution
    type
    ;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    instance
    shell_work
    program_names
    entry_paths
    file_source
    ;
  inherit (cymenixos.packages) nix-direnv writeText;
  direnv_instance =
    settings:
    instance {
      key = "shell.project_variables";
      scope = "session";
      flavor.session.shell = {
        adapter = "zsh";
        project_variables = {
          adapter = "direnv";
          adapters.direnv = settings;
        };
      };
    };
  direnv = direnv_instance { };
  adapter =
    cymenixos.tree.nodes."flavors/session/shell/project_variables".adapters.direnv;
  stated_direnv = direnv_instance {
    environment_difference = "concealment";
    warning.timeout.milliseconds = 360000000;
    nix_extension = nix-direnv;
  };
  configuration_source =
    outcome: file_source ".config/direnv/direnv.toml" outcome.contributions;
  inherit (direnv) contributions;
  work = shell_work contributions;
in
[
  {
    name = "a machine with the project variables of direnv assembles";
    outcome = map cymenixos.error.description direnv.errors;
    expectation = [ ];
  }
  {
    name = "direnv places its configuration alone in the home by default";
    outcome = entry_paths "files" contributions;
    expectation = [ ".config/direnv/direnv.toml" ];
  }
  {
    name = "direnv installs direnv alone for its user by default";
    outcome = program_names contributions;
    expectation = [ "direnv" ];
  }
  {
    name = "direnv states no setting of its own configuration by default";
    outcome = configuration_source direnv;
    expectation = "${writeText "direnv.toml" "[global]\n\n"}";
  }
  {
    name = "a stated extension of nix places its library and its program in the home";
    outcome = {
      files = entry_paths "files" stated_direnv.contributions;
      programs = program_names stated_direnv.contributions;
    };
    expectation = {
      files = [
        ".config/direnv/direnv.toml"
        ".config/direnv/lib/nix-direnv.sh"
      ];
      programs = [
        "direnv"
        "nix-direnv"
      ];
    };
  }
  {
    name = "a concealed difference and a timeout of the warning reach the configuration";
    outcome = configuration_source stated_direnv;
    expectation = "${writeText "direnv.toml" ''
      [global]
      hide_env_diff = true
      warn_timeout = "360000000ms"
    ''}";
  }
  {
    name = "a difference of the environment direnv does not know is refused";
    outcome = map (stated_error: stated_error.variant) (
      type.errors {
        type = adapter.settings;
        value.environment_difference = "omission";
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "direnv keeps the directory of its allowances across a boot";
    outcome = contribution.values [
      "persistence"
      "directories"
    ] contributions;
    expectation = [ ".local/share/direnv" ];
  }
  {
    name = "direnv hooks into the body of the initialization of zsh";
    outcome = attrNames work.initialization.body;
    expectation = [ "zsh" ];
  }
]
