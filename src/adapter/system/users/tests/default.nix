{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  users = import ../. { inherit cymenixos; };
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
    name = "the users are an option that belongs to the machine";
    outcome = {
      adapters = users.adapters.name;
      markers = map (marker: marker.name) users.markers;
    };
    expectation = {
      adapters = "optional";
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
      accounts.alice.shell = shell;
    };
    expectation = [ ];
  }
  {
    name = "an account has no identifier by default, so the transition allocates one";
    outcome =
      (filling {
        type = users.settings;
        value.accounts.alice = { };
      }).accounts.alice.identifier;
    expectation = null;
  }
  {
    name = "an account with an identifier conforms to the users";
    outcome = errors { accounts.alice.identifier = 1000; };
    expectation = [ ];
  }
  {
    name = "the users know no file of a password, which only an adapter knows";
    outcome = errors { accounts.alice.password_file = "/persist/secrets/alice"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a shell of an account is a package and never a path";
    outcome = errors { accounts.alice.shell = "/bin/zsh"; };
    expectation = [ "type_mismatch" ];
  }
]
