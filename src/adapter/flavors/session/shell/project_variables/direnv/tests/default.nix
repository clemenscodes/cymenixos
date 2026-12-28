{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (cymenixos)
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
    shell_work
    shell_languages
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
    environment_difference = false;
    warning.timeout.milliseconds = 360000000;
    nix_extension = nix-direnv;
  };
  configuration_source =
    outcome: file_source ".config/direnv/direnv.toml" (offered_values outcome);
  realization_values = offered_values direnv;
  work = shell_work realization_values;
in
[
  {
    name = "a machine with the project variables of direnv assembles";
    outcome = map cymenixos.error.description direnv.errors;
    expectation = [ ];
  }
  {
    name = "direnv writes its configuration alone in the home by default";
    outcome = entry_paths "files" realization_values;
    expectation = [ ".config/direnv/direnv.toml" ];
  }
  {
    name = "direnv installs direnv alone for its user by default";
    outcome = program_names realization_values;
    expectation = [ "direnv" ];
  }
  {
    name = "direnv states no setting of its own configuration by default";
    outcome = configuration_source direnv;
    expectation = "${writeText "direnv.toml" "[global]\n\n"}";
  }
  {
    name = "a stated extension of nix writes its library and its program in the home";
    outcome = {
      files = entry_paths "files" (offered_values stated_direnv);
      programs = program_names (offered_values stated_direnv);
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
    name = "the difference of the environment is a boolean, never a text";
    outcome = map (stated_error: stated_error.variant) (
      type.errors {
        type = adapter.settings;
        value.environment_difference = "omission";
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "direnv retains the directory of its allowances across a boot";
    outcome = cymenixos.linux.field_values [
      "persistence"
      "directories"
    ] realization_values;
    expectation = [ ".local/share/direnv" ];
  }
  {
    name = "direnv hooks into the body of the initialization of zsh";
    outcome = shell_languages work.initialization.body;
    expectation = [ "z_shell" ];
  }
]
