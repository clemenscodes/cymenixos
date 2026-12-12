{ cymenixos, platform, ... }:
let
  inherit (builtins) attrNames;
  zoxide_directory = "${cymenixos.packages.zoxide}";
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture) instance shell_work program_names;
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
  command_work = shell_work (zoxide_instance { command = "j"; }).contributions;
  inherit (zoxide) contributions;
  work = shell_work contributions;
in
[
  {
    name = "a machine whose shell navigates with zoxide assembles";
    outcome = map cymenixos.error.description zoxide.errors;
    expectation = [ ];
  }
  {
    name = "zoxide installs its program for its user";
    outcome = program_names contributions;
    expectation = [ "zoxide" ];
  }
  {
    name = "zoxide initializes zsh in the body of its initialization";
    outcome = attrNames work.initialization.body;
    expectation = [ "zsh" ];
  }
  {
    name = "zoxide keeps its own command z by default";
    outcome = work.initialization.body.zsh;
    expectation = "eval \"$(${zoxide_directory}/bin/zoxide init zsh)\"\n";
  }
  {
    name = "a stated command of zoxide reaches its initialization";
    outcome = command_work.initialization.body.zsh;
    expectation = "eval \"$(${zoxide_directory}/bin/zoxide init zsh --cmd j)\"\n";
  }
  {
    name = "zoxide brings no alias and no conclusion";
    outcome = {
      inherit (work) aliases;
      inherit (work.initialization) conclusion;
    };
    expectation = {
      aliases = { };
      conclusion.zsh = null;
    };
  }
]
