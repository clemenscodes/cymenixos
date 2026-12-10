{ cymenixos, platform, ... }:
let
  inherit (builtins) attrNames;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture) instance shell_work program_names;
  zoxide = instance {
    key = "shell.navigation.adapters.zoxide";
    scope = "session";
    flavor.session.shell = {
      adapter = "zsh";
      navigation.adapter = [ "zoxide" ];
    };
  };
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
