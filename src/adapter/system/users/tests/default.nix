{ core, platform }:
let
  inherit (core.module_system) filling type;
  users = import ../. { inherit core platform; };
  shell = {
    type = "derivation";
    outPath = "/zsh";
  };
  errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = users.settings;
        inherit value;
      }
    );
in
[
  {
    name = "the users are required and belong to the machine";
    outcome = {
      presence = users.presence.name;
      markers = map (marker: marker.name) users.markers;
    };
    expectation = {
      presence = "requirement";
      markers = [ "authority.machine" ];
    };
  }
  {
    name = "the users state no account beside root by default";
    outcome =
      (filling {
        type = users.settings;
        value = { };
      }).accounts;
    expectation = { };
  }
  {
    name = "an account with its login conforms to the users";
    outcome = errors {
      accounts.alice = {
        inherit shell;
        password_file = "/persist/secrets/alice";
        groups = [ "wheel" ];
      };
    };
    expectation = [ ];
  }
  {
    name = "a shell of an account is a package and never a path";
    outcome = errors { accounts.alice.shell = "/bin/zsh"; };
    expectation = [ "type_mismatch" ];
  }
]
