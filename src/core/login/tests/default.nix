{ core }:
let
  inherit (core.login.structures) login;
  inherit (core.module_system) filling type;
in
[
  {
    name = "an empty login runs the shell of its platform";
    outcome = filling {
      type = login;
      value = { };
    };
    expectation.shell = null;
  }
  {
    name = "the shell of a login is a package and never a path";
    outcome = map (entry: entry.variant) (
      type.errors {
        type = login;
        value.shell = "/bin/zsh";
      }
    );
    expectation = [ "type_mismatch" ];
  }
]
