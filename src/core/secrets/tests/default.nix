{ core }:
let
  inherit (core.module_system) filling type;
  inherit (core.secrets.structures) secret identities;
in
[
  {
    name = "a secret belongs to the machine by default";
    outcome = filling {
      type = secret;
      value.name = "wifi";
    };
    expectation = {
      name = "wifi";
      owner = null;
    };
  }
  {
    name = "the identities of the core name the identity of the decryption alone";
    outcome = map (stated_error: stated_error.variant) (
      type.errors {
        type = identities;
        value.remote_shell = "/etc/ssh/host_key";
      }
    );
    expectation = [
      "field_excess"
      "field_absence"
    ];
  }
]
