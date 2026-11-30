{ core, platform }:
let
  inherit (platform.structures.login) login;
  inherit (core.module_system) filling type;
  variants =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = login;
        inherit value;
      }
    );
in
[
  {
    name = "an empty login has a locked password, no shell and no groups";
    outcome = filling {
      type = login;
      value = { };
    };
    expectation = {
      password_file = null;
      shell = null;
    };
  }
  {
    name = "the shell of a login is a package and never a path";
    outcome = variants { shell = "/bin/zsh"; };
    expectation = [ "type_mismatch" ];
  }
]
