{
  cymenixos,
  fixture,
  ...
}:
let
  zoxide_directory = "${cymenixos.packages.zoxide}";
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
    ;
  zoxide_instance =
    settings:
    instance {
      key = "shell.navigation.adapters.zoxide";
      scope = "session";
      flavor.session.shell = {
        adapter = "zsh";
        navigation = {
          adapter = [ "zoxide" ];
          adapters.zoxide = settings;
        };
      };
    };
  zoxide = zoxide_instance { };
  command_work = shell_work (
    offered_values (zoxide_instance {
      command = "j";
    })
  );
  realization_values = offered_values zoxide;
  work = shell_work realization_values;
in
[
  {
    name = "a machine whose shell navigates with zoxide assembles";
    outcome = map cymenixos.error.description zoxide.errors;
    expectation = [ ];
  }
  {
    name = "zoxide offers the program of its package";
    outcome = zoxide.interface.program;
    expectation = "${zoxide_directory}/bin/zoxide";
  }
  {
    name = "zoxide installs its program for its user";
    outcome = program_names realization_values;
    expectation = [ "zoxide" ];
  }
  {
    name = "zoxide initializes zsh in the body of its initialization";
    outcome = shell_languages work.initialization.body;
    expectation = [ "z_shell" ];
  }
  {
    name = "zoxide retains its own command z by default";
    outcome = work.initialization.body.z_shell;
    expectation = "eval \"$(${zoxide_directory}/bin/zoxide init zsh)\"\n";
  }
  {
    name = "a stated command of zoxide reaches its initialization";
    outcome = command_work.initialization.body.z_shell;
    expectation = "eval \"$(${zoxide_directory}/bin/zoxide init zsh --cmd j)\"\n";
  }
  {
    name = "zoxide brings no conclusion";
    outcome = shell_languages work.initialization.conclusion;
    expectation = [ ];
  }
]
