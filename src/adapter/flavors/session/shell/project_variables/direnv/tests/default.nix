{ cymenixos, platform, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos)
    contribution
    ;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    instance
    shell_work
    program_names
    entry_paths
    ;
  direnv = instance {
    key = "shell.project_variables";
    scope = "session";
    flavor.session.shell = {
      adapter = "zsh";
      project_variables.adapter = "direnv";
    };
  };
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
    name = "direnv places its configuration and its library in the home";
    outcome = entry_paths "files" contributions;
    expectation = [
      ".config/direnv/direnv.toml"
      ".config/direnv/lib/nix-direnv.sh"
    ];
  }
  {
    name = "direnv installs direnv and nix-direnv for its user";
    outcome = program_names contributions;
    expectation = [
      "direnv"
      "nix-direnv"
    ];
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
